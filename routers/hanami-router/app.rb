# frozen-string-literal: true

require "hanami/router"

App = Hanami::Router.new do
  RouterPerformance::Generator.each_route do |route, index|
    get route, id: /\d+/, slug: /[^\.]+/, to: ->(env) {
      params = env["router.params"]
      [200, {"Content-Type" => "text/plain"}, ["#{index}:#{params[:id]}:#{params[:format]}"]]
    }
  end
end
