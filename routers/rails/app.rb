require 'action_controller/railtie'

class ApplicationController < ActionController::Base
end

class MainController < ApplicationController
  def self.add_action(index)
    define_method("show_#{index}") do
      self.response_body = "#{index}:#{params[:id]}:#{params[:format]}"
    end
    "main#show_#{index}"
  end
end

class Application < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.secret_key_base            = 'secret'
  config.cache_classes              = true
  config.eager_load                 = true
  config.public_file_server.enabled = false
  config.active_support.deprecation = :stderr
  config.logger                     = Logger.new('/dev/null')
  config.logger.level               = 4
  config.log_level                  = :error 
  config.consider_all_requests_local = false
  config.action_dispatch.log_rescued_responses = false

  config.middleware.delete(Rack::Lock)

  routes.append do
    RouterPerformance::Generator.each_route do |route, index|
      get route, to: MainController.add_action(index), constraints: { id: /\d+/, slug: /[^\.]+/ }
    end
  end
end

Rails.application.initialize!
App = Rails.application
