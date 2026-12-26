# frozen_string_literal: true

module Admin
  # Opens the admin page of a record from its public id ("usr_..."). The prefix
  # comes from each model's set_public_id_prefix.
  class PublicIdLookupController < Admin::ApplicationController
    PATHS = {
      Term    => :admin_term_path,
      Course  => :admin_course_path,
      Faculty => :admin_faculty_path,
      User    => :admin_user_path
    }.freeze

    MODELS_BY_PREFIX = PATHS.keys.index_by(&:public_id_prefix).freeze

    def redirect
      authorize :admin, :access_admin_endpoints?

      record, error = find_record
      return redirect_to(admin_root_path, alert: error) if error

      redirect_to send(PATHS.fetch(record.class), record)
    end

    private

    # [record, nil], or [nil, message].
    def find_record
      public_id = params[:public_id].to_s.strip.downcase
      return [ nil, "Public ID is required" ] if public_id.blank?

      prefix = public_id.split("_").first
      model  = MODELS_BY_PREFIX[prefix]
      return [ nil, "Unknown public ID prefix: #{prefix}" ] unless model

      record = model.find_by_public_id(public_id)
      return [ nil, "Record not found for public ID: #{public_id}" ] unless record

      [ record, nil ]
    end
  end
end
