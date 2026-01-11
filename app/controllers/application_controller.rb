class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  # Note: allow_browser is only available in Rails 7.1+
  # allow_browser versions: :modern
end
