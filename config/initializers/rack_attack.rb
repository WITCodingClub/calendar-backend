# frozen_string_literal: true

require Rails.root.join("app/lib/request_paths")
require Rails.root.join("app/lib/bearer_token")

class Rack::Attack
  # Rack::Attack reads the cache on every request and rescues only Redis and
  # Dalli errors. Solid Cache rescues only timeouts and lost connections, so a
  # missing table or another database error would fail every request. This
  # wrapper reports the error and fails open: the request goes through without
  # a limit until the cache works again.
  class FailOpenStore < SimpleDelegator
    %i[read write increment delete].each do |method_name|
      define_method(method_name) do |*args, **options|
        __getobj__.public_send(method_name, *args, **options)
      rescue ActiveRecord::ActiveRecordError => error
        Rails.error.report(error, handled: true, severity: :warning, source: "rack_attack.cache")
        nil
      end
    end
  end

  # Use Rails.cache (Solid Cache in production, null store in test)
  Rack::Attack.cache.store = FailOpenStore.new(Rails.cache)

  # The names of the throttles that other code reads: the GraphQL schema and
  # controller, the MCP tools, and the discovery docs.
  API_USER_THROTTLE        = "api/user"
  API_IP_THROTTLE          = "api/ip"
  CATALOG_IP_THROTTLE      = "catalog/ip"
  CATALOG_SEMANTIC_THROTTLE = "catalog/semantic"

  # Public, unauthenticated catalog API. Kept as one predicate so the throttle
  # and blocklist rules below cannot drift apart.
  # /api/graphql only redirects to /api/v1/graphql, but it counts too, so a
  # client cannot use the redirect to skip the limit.
  PUBLIC_CATALOG_PATH = lambda do |req|
    req.path.start_with?(RequestPaths::PUBLIC_CATALOG_PREFIX) || RequestPaths::GRAPHQL.include?(req.path)
  end

  # Files and docs written for search engines and AI agents. robots.txt tells
  # every agent it may read them, so the agent blocklist must not refuse them.
  # The discovery documents (/.well-known/api-catalog, the AI Catalog, and
  # the MCP Server Card) are for agents too.
  AGENT_READABLE_PATHS = [
    "/robots.txt", "/sitemap.xml", "/llms.txt",
    "/.well-known/api-catalog", RequestPaths::AI_CATALOG, RequestPaths::MCP_SERVER_CARD
  ].freeze

  # Anonymous usage events from the extension, and Content Security Policy
  # reports. Many students share one campus IP address, and one page view can
  # send several reports without a token, so each gets its own budget and does
  # not use up the anonymous API limit that sign-in needs.
  # The display feed has its own budget too, because TRMNL polls every display
  # from a few shared servers.
  OWN_BUDGET_PATHS = [
    RequestPaths::EXTENSION_EVENTS, RequestPaths::CSP_REPORTS, RequestPaths::DISPLAY_TODAY
  ].freeze

  # The endpoints that MCP clients call from their own servers (docs/mcp.md).
  # The clients' User-Agents are not browsers, so the agent blocklist skips
  # these paths. /api/oauth/authorize is a browser page and keeps the normal
  # rules. For the shared addresses of claude.ai and ChatGPT, see ip_key.
  MCP_CLIENT_PATH = lambda do |req|
    req.path == RequestPaths::MCP ||
      RequestPaths::OAUTH_CLIENT.include?(req.path) ||
      req.path.start_with?(RequestPaths::OAUTH_METADATA_PREFIX)
  end

  # OkComputer, which uptime monitors call. UptimeRobot's User-Agent says
  # "bot", so the agent blocklist skips these paths. The throttles still apply,
  # because each request runs the database and cache checks. The gem mounts
  # itself at /okcomputer too.
  OKCOMPUTER_PATH = %r{\A/(healthchecks|okcomputer)(/\w+)?(\.\w+)?/?\z}

  AGENT_READABLE_PATH = lambda do |req|
    AGENT_READABLE_PATHS.include?(req.path) ||
      req.path == "/docs" ||
      req.path.start_with?("/docs/") ||
      PUBLIC_CATALOG_PATH.call(req)
  end

  # ===========================================================================
  # SAFELISTS
  # ===========================================================================

  safelist("disable-rack-attack") { |_req| ENV["DISABLE_RACK_ATTACK"] == "true" }

  safelist("allow-localhost") do |req|
    [ "127.0.0.1", "::1" ].include?(req.ip) if Rails.env.development?
  end

  # Exact paths: a prefix such as "/up" would also let "/upload" skip every
  # limit and blocklist.
  HEALTHCHECK_PATHS = [ "/up", "/up.json" ].freeze

  safelist("allow-healthchecks") do |req|
    HEALTHCHECK_PATHS.include?(req.path)
  end

  # Admins and users with the bypass flag skip per-user API limits
  safelist("allow-privileged-users") do |req|
    next false unless req.path.start_with?("/api/")

    user_id = extract_user_id(req)
    next false unless user_id

    # Api::TokenAuthentication uses this user, so the request loads it once.
    user = req.env[JWT_USER_ENV_KEY] = User.find_by(id: user_id)
    user&.admin_access? || (user && Flipper.enabled?(FeatureFlags::BYPASS_RATE_LIMITS, user))
  end

  # ===========================================================================
  # BLOCKLISTS
  # ===========================================================================

  # Blocks each scanner request, but does not ban the IP address. Many
  # students share one campus address, so a ban for one student's scanner
  # would lock the whole campus out. The req/ip throttle still slows a scanner.
  blocklist("block-suspicious-requests") do |req|
    suspicious_request?(req)
  end

  blocklist("block-suspicious-agents") do |req|
    next false if Rails.env.test?

    suspicious_agent?(req)
  end

  # ===========================================================================
  # GLOBAL THROTTLES
  # ===========================================================================

  # A request with a valid API token counts against api/user instead. Many
  # students share one campus address, and their extension calls would use up
  # one budget for all of them.
  #
  # Sign-in callbacks, extension events, and CSP reports have their own
  # per-IP budgets and skip this rule, so a busy campus address cannot use up
  # req/ip and then lose sign-in. 3000 in 5 minutes is 600 a minute, which is
  # more than catalog/ip and api/ip together (spec/initializers/rack_attack_spec.rb).
  throttle("req/ip", limit: 3000, period: 5.minutes) do |req|
    next if req.path.start_with?("/assets", "/packs", "/rails/active_storage", "/auth/", "/oauth/")
    next if OWN_BUDGET_PATHS.include?(req.path)

    ip_key(req) unless extract_user_id(req)
  end

  # ===========================================================================
  # OAUTH THROTTLES
  # ===========================================================================

  # One sign-in uses at least two of these requests, and many students share
  # one campus address. Google and Microsoft check the codes themselves.
  # 120 a minute lets about 60 students on one address sign in each minute.
  throttle("oauth/callbacks", limit: 120, period: 1.minute) do |req|
    req.ip if req.path.start_with?("/auth/", "/oauth/")
  end

  # ===========================================================================
  # MCP PLATFORM THROTTLES
  # ===========================================================================

  # claude.ai and ChatGPT send every student's MCP requests from a few
  # addresses (McpPlatforms). The per-IP rules skip those addresses (ip_key),
  # and api/user limits each student. This one high limit for each address
  # is the backstop for the requests that carry no token: discovery,
  # registration, and the token exchange.
  throttle("mcp/platform", limit: 3000, period: 1.minute) do |req|
    req.ip if McpPlatforms.include?(req.ip)
  end

  # ===========================================================================
  # API THROTTLES
  # ===========================================================================

  throttle(API_USER_THROTTLE, limit: 100, period: 1.minute) do |req|
    extract_user_id(req) if req.path.start_with?("/api/")
  end

  # Sized for a campus address that many students share.
  throttle(API_IP_THROTTLE, limit: 120, period: 1.minute) do |req|
    if req.path.start_with?("/api/") && !PUBLIC_CATALOG_PATH.call(req) &&
       !OWN_BUDGET_PATHS.include?(req.path) && !extract_user_id(req)
      ip_key(req)
    end
  end

  throttle("api/extension-events", limit: 120, period: 1.minute) do |req|
    req.ip if req.path == RequestPaths::EXTENSION_EVENTS
  end

  throttle("api/csp-reports", limit: 60, period: 1.minute) do |req|
    req.ip if req.path == RequestPaths::CSP_REPORTS
  end

  # The public catalog API is meant to be consumed anonymously, so it gets its
  # own, more generous budget instead of the anonymous API limit (api/ip).
  throttle(CATALOG_IP_THROTTLE, limit: 300, period: 1.minute) do |req|
    ip_key(req) if PUBLIC_CATALOG_PATH.call(req)
  end

  # A semantic search embeds the query, which costs an API call whenever the
  # words are new. The cache absorbs the repeats; this limit absorbs the rest.
  # GraphQL carries its query in the body, so this rule cannot see it.
  # Analyzers::SemanticSearchLimit runs this throttle again, through
  # semantic_search_throttled?, when a GraphQL query asks for a search. The
  # MCP tools run it the same way (McpTools::BaseTool). All three count by
  # Catalog::SemanticSearch.requested?. A request with a user's token counts
  # against that user, not the address.
  GRAPHQL_SEMANTIC_SEARCH_ENV_KEY = "calendar.graphql_semantic_search"

  throttle(CATALOG_SEMANTIC_THROTTLE, limit: 30, period: 1.minute) do |req|
    if req.env[GRAPHQL_SEMANTIC_SEARCH_ENV_KEY] ||
       (req.path.start_with?(RequestPaths::PUBLIC_CATALOG_PREFIX) && Catalog::SemanticSearch.requested?(req.GET["semantic"], req.GET["q"]))
      user_id = extract_user_id(req)
      user_id ? "user:#{user_id}" : ip_key(req)
    end
  end

  # The schedule builder (docs/public-catalog-api.md) searches in each
  # request, and POST responses get no edge cache. catalog/ip also counts
  # these requests. The extension calls the count route each time the student
  # changes an answer, so the count gets a larger budget than the full
  # search. Each search stops at 0.25 seconds of work, and a search with no
  # schedule at 0.5 (Catalog::ScheduleOptions::Budget), so one address uses
  # at most about 0.6 of one CPU. Many addresses together cannot take every
  # Puma thread: Catalog::ScheduleOptions::Slots runs at most one search fewer
  # than the thread count at once, and answers 503 when every slot is in use.
  # A request with a token counts against the user. A hosted MCP
  # client's address skips both, the same as the other per-IP rules (ip_key).
  SCHEDULE_OPTIONS_PATH       = "#{RequestPaths::PUBLIC_CATALOG_PREFIX}/schedule_options".freeze
  SCHEDULE_OPTIONS_COUNT_PATH = "#{SCHEDULE_OPTIONS_PATH}/count".freeze

  throttle("catalog/schedule-options", limit: 30, period: 1.minute) do |req|
    schedule_options_key(req) if req.post? && route_path(req) == SCHEDULE_OPTIONS_PATH
  end

  throttle("catalog/schedule-options-count", limit: 90, period: 1.minute) do |req|
    schedule_options_key(req) if req.post? && route_path(req) == SCHEDULE_OPTIONS_COUNT_PATH
  end

  # The batch path shares this budget. A batch counts as one request, and it
  # processes only its first term inside the request.
  #
  # The router also accepts a format suffix ("/api/process_courses.json"), a
  # trailing slash, and repeated slashes. Normalize the path the same way the
  # router does, so these variants use the same budget.
  PROCESS_COURSES_PATH = %r{\A/api/process_courses(?:/batch)?(?:\.[^/.?]+)?\z}

  throttle("api/process-courses", limit: 5, period: 1.minute) do |req|
    path = ActionDispatch::Journey::Router::Utils.normalize_path(req.path)
    user_id = extract_user_id(req) if req.post? && PROCESS_COURSES_PATH.match?(path)
    "process-courses:#{user_id}" if user_id
  end

  throttle("api/preview-template", limit: 10, period: 1.minute) do |req|
    user_id = extract_user_id(req) if req.post? && route_path(req) == "/api/calendar_preferences/preview"
    "preview:#{user_id}" if user_id
  end

  # Passkey sign-in and onboarding both mint a token without one, so they carry
  # no user to bucket by. Each one also calls Google or checks a signature.
  # The budget must still let a campus address that many students share sign
  # in during registration.
  UNAUTHENTICATED_TOKEN_PATHS = [
    "/api/user/onboard",
    "/api/user/passkeys/authentication_options",
    "/api/user/passkeys/authenticate"
  ].freeze

  throttle("api/token-mint", limit: 60, period: 1.minute) do |req|
    req.ip if req.post? && UNAUTHENTICATED_TOKEN_PATHS.include?(route_path(req))
  end

  # ===========================================================================
  # CALENDAR FEED THROTTLES
  # ===========================================================================

  # One limit for each feed. There is no limit for each IP address: Google,
  # Cozi, and other calendar apps fetch every subscriber's feed from a small
  # set of servers, so a limit for each IP would stop all their feeds at once.
  # The cache key holds a digest, so the cache never stores a working token.
  # The format suffix is dropped, so "/calendar/<token>.ics" uses the same
  # budget as "/calendar/<token>".
  throttle("calendar/token", limit: 60, period: 1.hour) do |req|
    if req.path.start_with?(RequestPaths::CALENDAR_FEED_PREFIX)
      token = route_path(req).delete_prefix(RequestPaths::CALENDAR_FEED_PREFIX)
      "calendar:#{OpenSSL::Digest::SHA256.hexdigest(token)}" if token.present?
    end
  end

  # ===========================================================================
  # DISPLAY FEED THROTTLES
  # ===========================================================================

  # One limit for each display token (docs/display-feed.md). A display polls
  # at most every 5 minutes, which is 12 an hour. The cache key holds a
  # digest, so the cache never stores a working token. A request with no
  # token gets the demo data and counts only against display/ip.
  throttle("display/token", limit: 60, period: 1.hour) do |req|
    if route_path(req) == RequestPaths::DISPLAY_TODAY
      token = DisplayToken.from_header(req.get_header("HTTP_AUTHORIZATION"))
      "display:#{OpenSSL::Digest::SHA256.hexdigest(token)}" if token
    end
  end

  # TRMNL polls every display from a few shared servers, so this path skips
  # req/ip (OWN_BUDGET_PATHS) and gets a larger budget for each address.
  # 6000 in 5 minutes is 20 a second, which is about 6000 displays that poll
  # every 5 minutes from one address. It stops one address that sends many
  # requests with random tokens.
  throttle("display/ip", limit: 6000, period: 5.minutes) do |req|
    req.ip if route_path(req) == RequestPaths::DISPLAY_TODAY
  end

  # ===========================================================================
  # MEETING LINK THROTTLES
  # ===========================================================================

  # The public one-time meeting link page (/meet/:token). A guest needs a few
  # page views. A tight budget keeps anyone from guessing tokens, and a booking
  # sends an email and makes a calendar event, so picks get less.
  MEETING_LINK_PATH = %r{\A#{RequestPaths::MEETING_LINK_PREFIX}([^/]+)(?:/sign_in)?\z}

  # The token that the router reads from the path, or nil on another page. The
  # router ignores a format suffix and decodes "%41", so both spellings of a link
  # must count against the same budget.
  def self.meeting_link_token(req)
    token = MEETING_LINK_PATH.match(route_path(req))&.[](1)
    token && CGI.unescapeURIComponent(token)
  end

  throttle("meet/ip", limit: 30, period: 1.minute) do |req|
    req.ip if meeting_link_token(req)
  end

  throttle("meet/pick/ip", limit: 5, period: 10.minutes) do |req|
    req.ip if req.post? && meeting_link_token(req)
  end

  # One link gets a fixed budget, whatever the number of IP addresses. The
  # cache key holds a digest, so the cache never stores a working token.
  throttle("meet/token", limit: 60, period: 1.hour) do |req|
    token = meeting_link_token(req)
    "meet:#{OpenSSL::Digest::SHA256.hexdigest(token)}" if token
  end

  # ===========================================================================
  # ADMIN THROTTLES
  # ===========================================================================

  # Keyed by the signed-in user, not by the session cookie: the cookie store
  # encrypts the session again on each response, so the cookie value changes
  # on every request. A request with no signed-in user is keyed by IP address.
  throttle("admin/session", limit: 1000, period: 5.minutes) do |req|
    admin_actor(req) if req.path.start_with?("/admin")
  end

  throttle("admin/destructive", limit: 100, period: 1.minute) do |req|
    if req.path.start_with?("/admin") && (req.delete? || req.path.include?("revoke") || req.path.include?("destroy"))
      admin_actor(req)
    end
  end

  # ===========================================================================
  # CUSTOM RESPONSES
  # ===========================================================================

  self.throttled_responder = lambda do |request|
    match_data  = request.env["rack.attack.match_data"]
    retry_after = seconds_until_reset(match_data)

    # RateLimitHeaders adds the RateLimit and RateLimit-Policy fields to an
    # API 429, so this response sends only Retry-After.
    headers = {
      "content-type" => "application/json",
      "retry-after"  => retry_after.to_s
    }

    body = {
      error:       "Rate limit exceeded",
      code:        "RATE_LIMITED",
      message:     "Too many requests. Please try again later.",
      retry_after: retry_after
    }.to_json

    [ 429, headers, [ body ] ]
  end

  self.blocklisted_responder = lambda do |_request|
    body = { error: "Forbidden", code: "FORBIDDEN", message: "Request blocked" }.to_json

    [ 403, { "Content-Type" => "application/json" }, [ body ] ]
  end

  # ===========================================================================
  # HELPERS
  # ===========================================================================

  # Up to five rules ask for the user on one API request. Decode the token once
  # and keep the answer on the request.
  JWT_USER_ID_ENV_KEY = "rack.attack.jwt_user_id"

  # The user that the privileged-users safelist loaded for the token.
  JWT_USER_ENV_KEY = "rack.attack.jwt_user"

  # Crawlers, bots, and clients with no User-Agent get no access to the app
  # pages. Agents may still read the files and docs written for them, and data
  # tools, which often send no User-Agent, may still read the catalog API.
  # Calendar apps may fetch the ICS feed, displays such as TRMNL the display
  # feed, and uptime monitors the health checks.
  def self.suspicious_agent?(req)
    return false if AGENT_READABLE_PATH.call(req)
    return false if MCP_CLIENT_PATH.call(req)
    return false if req.path.start_with?(RequestPaths::CALENDAR_FEED_PREFIX)
    return false if route_path(req) == RequestPaths::DISPLAY_TODAY
    return false if OKCOMPUTER_PATH.match?(req.path)

    ua = req.user_agent.to_s.downcase
    suspicious = ua.include?("scraper") ||
                 (ua.include?("bot") && ua.exclude?("googlebot")) ||
                 ua.include?("crawler") ||
                 ua.empty?

    # Checked last, because it runs the router.
    suspicious && !unknown_path?(req)
  end

  # A path with no route gets the 404 page, which tells an agent that the page
  # does not exist and where to look instead. A 403 says that the page exists
  # and that the agent may not read it.
  def self.unknown_path?(req)
    Rails.application.routes.recognize_path(req.path, method: req.request_method)
    false
  rescue ActionController::RoutingError
    true
  rescue StandardError
    # A route constraint that needs a session, such as Devise's authenticate,
    # can raise here. That path is an app page, so keep blocking it.
    false
  end

  def self.suspicious_request?(req)
    CGI.unescape(req.query_string).include?("/etc/passwd") ||
      req.path.include?("/etc/passwd") ||
      req.path.include?("wp-admin") ||
      req.path.include?("wp-login") ||
      req.path.include?("phpMyAdmin") ||
      req.path.include?(".env") ||
      req.path.include?("..")
  end

  # Throttles use fixed windows. A client may send again when the window that
  # counted the request ends, not one whole period later.
  def self.seconds_until_reset(match_data)
    period = match_data[:period].to_i
    period - (match_data[:epoch_time].to_i % period)
  end

  # The path as the router reads it: repeated and trailing slashes and the
  # format suffix ("/api/user/onboard.json") removed, so these variants use the
  # same budget as the plain path.
  def self.route_path(req)
    ActionDispatch::Journey::Router::Utils.normalize_path(req.path).sub(%r{\.[^/.]+\z}, "")
  end

  def self.schedule_options_key(req)
    user_id = extract_user_id(req)
    user_id ? "user:#{user_id}" : ip_key(req)
  end

  # Devise keeps the signed-in user id in the session. Reading it needs no
  # database query.
  def self.admin_actor(req)
    user_id = Array(req.session["warden.user.user.key"]).dig(0, 0)
    user_id ? "user:#{user_id}" : "ip:#{req.ip}"
  rescue StandardError
    "ip:#{req.ip}"
  end

  # Runs the catalog/semantic throttle for a GraphQL query that asks for a
  # semantic search, so GraphQL and REST share one budget. The throttle data
  # goes on the request, so the response also sends the RateLimit fields.
  def self.semantic_search_throttled?(env)
    req = Rack::Attack::Request.new(env)
    return false if !enabled || configuration.safelisted?(req)

    env[GRAPHQL_SEMANTIC_SEARCH_ENV_KEY] = true
    throttles.fetch(CATALOG_SEMANTIC_THROTTLE).matched_by?(req)
  end

  # The user of the request's bearer token: an extension JWT, or an OAuth
  # access token of the MCP server. Both kinds count against the same
  # per-user limits.
  def self.extract_user_id(req)
    return req.env[JWT_USER_ID_ENV_KEY] if req.env.key?(JWT_USER_ID_ENV_KEY)

    req.env[JWT_USER_ID_ENV_KEY] = decode_user_id(req)
  end

  def self.decode_user_id(req)
    header = req.env["HTTP_AUTHORIZATION"]
    return nil unless header&.start_with?("Bearer ")

    token = BearerToken.from(header)
    return nil unless token

    # Verify signature and expiration. A forged/unsigned token must not be able
    # to grant the admin throttle safelist or a controlled throttle-bucket key.
    payload = JsonWebTokenService.decode(token)
    return payload[:user_id] if payload

    oauth_token = Doorkeeper::AccessToken.by_token(token)
    oauth_token.resource_owner_id if oauth_token&.accessible?
  rescue StandardError
    nil
  end

  # The address for a per-IP rule, or nil for a hosted MCP client's address
  # (McpPlatforms), which many students share. Their requests count per user
  # (api/user) and against mcp/platform instead.
  def self.ip_key(req)
    req.ip unless McpPlatforms.include?(req.ip)
  end
end

# Counts each 429 in calendar_rate_limited_total, by throttle (docs/metrics.md).
# The block looks up the class on each call, so code reloading still works.
ActiveSupport::Notifications.subscribe("throttle.rack_attack") do |*, payload|
  RateLimitSubscriber.call(payload[:request])
end
