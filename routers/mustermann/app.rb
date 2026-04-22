# frozen-string-literal: true

require "mustermann/router"

App = Mustermann::Router.new(type: :rails) do
  RouterPerformance::Generator.each_route do |route, index|
    get route, capture: { id: /\d+/, slug: /[^\.]+/ } do |env|
      params = env["mustermann.match"]
      [200, {"content-type" => "text/plain"}, ["#{index}:#{params["id"]}:#{params["format"]}"]]
    end
  end
end
