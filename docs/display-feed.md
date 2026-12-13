# Display feed

An e-paper display, such as a TRMNL, can show a student's class day. The display polls `GET /display/today` with a display token. The answer has only what the screen needs, with every time already written as a label in America/New_York. The display template does no date math.

## The flag

The Flipper flag `display_feed` is off by default. The app checks it for the token owner, on the feed and on the dashboard page. While the flag is off for the owner, the feed answers 404 and the dashboard page answers 404. The flag is server only: `GET /api/user/feature_flags` does not send it to the extension.

## Display tokens

A person makes a token on the dashboard at Settings, Display tokens (`/dashboard/display_tokens`).

- The token starts with `witd_`. The page shows it one time, after the person makes it.
- The database keeps only its SHA-256 digest and its last 4 characters (`DisplayToken`).
- A person can have 5 active tokens. A revoked token stops working at once.
- The token reads one person's classes, final exams, and term dates. It cannot change data, and it does not open any other route. It is not a JWT and has no `UserSession`, so `Api::TokenAuthentication` refuses it.
- The token has no link to the Google or Microsoft credentials (`OauthCredential`) or to the ICS feed token (`calendar_token`).
- `last_used_at` is written at most one time in 5 minutes, so a poll does not write to the database each time.

## The feed

`GET /display/today` with the header `Authorization: Bearer witd_...`. The token is never read from the URL, so it stays out of the access logs.

| Request | Answer |
| --- | --- |
| No token, `Bearer ` with no value, or the word `Bearer` alone | `200` with demo data and `"demo": true` |
| A token that is wrong or revoked | `401` with `{ "error": "Invalid display token", "code": "UNAUTHORIZED" }` |
| A good token, flag off for the owner | `404` |
| A good token, flag on | `200` with the owner's day |

Every answer has `Cache-Control: private, no-store`.

The demo data lets a TRMNL recipe show a screen before its owner adds a token. The recipe's preview image also shows it. The courses and people in it are made up (`Displays::Demo`).

```mermaid
flowchart TD
  req["GET /display/today"] --> tok{"Bearer token?"}
  tok -- none --> demo["200: Displays::Demo"]
  tok -- yes --> auth{"DisplayToken.authenticate"}
  auth -- no match or revoked --> r401["401"]
  auth -- match --> flag{"display_feed on for the owner?"}
  flag -- no --> r404["404"]
  flag -- yes --> today["Displays::Today"] --> payload["Displays::Payload"] --> r200["200"]
  demo --> payload
```

### The answer

```json
{
  "version": 1,
  "demo": false,
  "mode": "now_next",
  "updated_label": "9:30 AM",
  "date_label": "Monday, Dec 7",
  "no_class_reason": null,
  "now":  { "course": "COMP 2350", "title": "Data Structures", "type": "Lecture",
            "start": "9:00 AM", "end": "10:15 AM", "location": "WENTW 212", "instructor": "A. Rivera" },
  "next": { "course": "MATH 2860", "...": "...", "starts_in_label": "in 3 hr 30 min" },
  "today": [ { "course": "COMP 2350", "...": "...", "status": "now" } ],
  "tomorrow": { "date_label": "Tuesday, Dec 8", "count": 1, "first": { "...": "..." }, "no_class_reason": null },
  "finals": [ { "course": "COMP 2350", "title": "Data Structures", "date_label": "Thu, Dec 17",
                "time": "8:00 AM - 10:00 AM", "location": "WENTW 212", "days_until": 10 } ],
  "term": { "name": "Fall 2026", "week_label": "Week 14 of 15", "ends_label": "Dec 15" }
}
```

- `mode` comes from the server:
  - `no_class`: today has no class meetings. This includes weekends, holidays, study days, the finals period, and days outside the term.
  - `now_next`: until the last class of today ends.
  - `tomorrow`: after the last class of today ends.
- `status` of each class today is `done`, `now`, `next`, or `later`.
- `no_class_reason` is the summary of the university calendar event that cancels classes, such as "Thanksgiving Break", or `null`.
- `finals` lists up to 4 of the owner's final exams from today on.
- `term` is the term whose dates cover today, or `Term.current` between terms. Weeks start on Monday, and week 1 holds the first day of the term. Before the term starts, `week_label` is "Starts <date>". After its last class day (finals week and the break), it is "Classes ended".
- All-day and asynchronous sections have no time of day, so the feed leaves them out.
- A change to the shape of the answer increases `version`.

### Where the data comes from

`Displays::Today` reads the owner's active enrollments and their meeting times for today and tomorrow. It removes the days with no classes (`UniversityCalendarEvent.no_class_dates_between`), as `BusyBlocks::MeetingSource` does. The class names are the catalog titles, not the person's own event title templates.

## Rate limit

`display/token` allows 60 requests an hour for each token. The key is a digest of the token, so the cache never stores a working token. TRMNL polls every display from a few shared servers, so this path skips `req/ip`. `display/ip` gives it a separate budget of 6000 requests in 5 minutes for each IP address. A request with no token counts only against `display/ip`. The controller and the throttle use the same `DisplayToken.from_header` method, so they agree on which requests have a token. The bot User-Agent check skips this path, as it does for the ICS feed.

## The TRMNL plugin

The plugin polls the feed with the polling strategy:

- URL: `https://<host>/display/today`
- Header: `Authorization: Bearer {{ token }}`
- A `token` custom field of the `password` type, optional, so an empty field shows the demo data.

TRMNL draws a new screen only after a poll returns. The `now_next` mode can therefore be late by one poll interval plus one device refresh. Use a 5-minute poll interval for a display that shows the class now.
