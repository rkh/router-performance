# frozen-string-literal: true

gen_dir = File.expand_path("generated", __dir__)
Dir.mkdir(gen_dir) unless File.directory?(gen_dir)

app_file = File.join(gen_dir, "app-#{RouterPerformance::Generator.size}.rb")

unless File.exist?(app_file)
  File.write(app_file, <<~RUBY)
    # frozen-string-literal: true

    require 'roda'

    class App < Roda

      route do |r|
        #{
        RouterPerformance::Generator.each_branch.map do |first, seconds|
          <<~RUBY

            r.on "segment-#{first}", Integer do |#{first}_id|
              #{
                seconds.map do |second, index|
                  %Q[r.is("segment-#{second}", /(\\d+)(?:-[^\\.]+)?(?:\\.(.+))?$/) { |id, format| "#{index}:\#{id}:\#{format}" }]
                end.join("\n  ")
              }
            end
          RUBY
        end.join("\n")
        }
      end
    end
  RUBY
end

# make sure we don't count the file generation time in the measurements
$start_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)
require app_file
