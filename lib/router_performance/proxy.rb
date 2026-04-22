# frozen-string-literal: true

require "rack/mock_request"

module RouterPerformance
  class Proxy
    def self.get(path)
      @proxy ||= new
      @proxy.get(path)
    end

    def initialize(app = App)
      @app  = app
      @envs = {}
    end

    def get(path, expected = 200)
      status, _, body = @app.call(env(path).dup)
      raise "Unexpected status #{status}" unless status == expected
      response = String.new
      body.each { |chunk| response << chunk }
      response
    end

    def env(path)
      @envs[path] ||= Rack::MockRequest.env_for(path, method: "GET")
    end

    def measure(paths, requests, threads: 2, hits: 2, repeats: 1, status: 200)
      segments = Array.new(threads) { [] }
      factor = (paths.size.to_f * hits / requests).ceil
      (requests / hits).times do |times|
        index  = times * factor # make sure we hit later paths as well
        thread = index % threads
        path   = paths[index % paths.size]
        env(path) # make sure these are populated before the measurement
        hits.times { segments[thread] << path }
      end

      repeats.times.map do
        start_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        threads.times.map do |index|
          Thread.new { segments[index].each { |path| get(path, status) }}
        end.each(&:join)
        time = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start_time

        # requests per second
        (requests / time).round
      end.max
    end
  end
end
