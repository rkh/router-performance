# frozen-string-literal: true
require 'sinatra/base'

class App < Sinatra::Base
  disable :protection

  RouterPerformance::Generator.each_route(:sinatra) do |route, index|
    get route, mustermann_opts: { capture: { id: /\d+/, slug: /[^\.]+/ } } do
      id = params["id"]
      format = params["format"]
      "#{index}:#{id}:#{format}"
    end
  end
end
