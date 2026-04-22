# frozen-string-literal: true
require "rake/clean"

RubyVM::YJIT.enable if defined?(RubyVM::YJIT)

CLEAN << FileList["routers/*/generated/*.rb"]
CLOBBER << FileList["routers/*/Gemfile.lock", "routers/*/config.ru", "reports/*"]

ENV["RACK_ENV"]    ||= "production"
ENV["RAILS_ENV"]   ||= ENV["RACK_ENV"]
ENV["ROUTE_COUNT"] ||= "100"

# load gems before activating bundler
load "Gemfile"

$routers = Dir.glob("routers/*/app.rb").map { |app| File.basename(File.dirname(app)) }.sort

def self.count_objects
  return unless defined?(ObjectSpace.count_objects)
  GC.start
  info = {}
  ObjectSpace.count_objects(info)
  info[:TOTAL] - info[:FREE]
end

def self.router_task(argument = nil, all: true, **options, &)
  argument ||= options
  name = argument.is_a?(Hash) ? argument.keys.first : argument

  if $router = ENV["ROUTER"] == "" ? nil : ENV["ROUTER"]
    $router_root = File.expand_path("routers/#{$router}")
    $router_root = File.expand_path(router) if !File.directory?($router_root)
    abort "Router #{$router} not found" unless File.directory?($router_root)
    task(argument, &)
    return
  end

  desc = Rake.application.last_description

  if all
    desc "#{desc} for all routers" if desc
    task name => "#{name}:all"
  end

  namespace name do
    newline = false
    show_tasks = false

    if all
      task(:show_tasks) { show_tasks = true }
      task all: :show_tasks
    end

    $routers.each do |router|
      desc "#{desc} for #{router}" if desc
      task(router) do
        if show_tasks
          $stderr.puts if newline
          $stderr.puts "\e[1mrake #{name}:\e[1;34m#{router}\e[0m"
        end
        system "rake", name.to_s, "ROUTER=#{router}"
        newline = true
      end
      task all: router if all
    end
  end
end

router_task :environment do
  gemfile = File.expand_path("Gemfile", $router_root)

  if File.exist?(gemfile)
    ENV["BUNDLE_GEMFILE"] = gemfile
    system "bundle", "install", chdir: $router_root unless File.exist?("#{gemfile}.lock")
    require "bundler/setup"
  end

  $LOAD_PATH.unshift File.expand_path("lib", __dir__)
  require "router_performance"

  app_file = File.expand_path("app.rb", $router_root)
  abort "Expected #{app_file} to define App" unless File.exist?(app_file)

  start_objects = count_objects
  $start_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  require app_file
  abort "expected #{$router_root}/app.rb to define App" unless defined?(App)
  $load_time = Process.clock_gettime(Process::CLOCK_MONOTONIC) - $start_time
  $allocations = count_objects - start_objects if start_objects
end

desc "Update dependencies"
router_task :update do
  gemfile = File.expand_path("Gemfile", $router_root)
  if File.exist?(gemfile)
    ENV["BUNDLE_GEMFILE"] = File.expand_path(gemfile)
    system "bundle", "update", "--all", chdir: $router_root
  else
    warn "No Gemfile found for #{$router}, skipping update"
  end
end

desc "Start HTTP server"
router_task :serve, all: false do
  lib = File.expand_path("lib", __dir__)
  Dir.chdir($router_root) do
    File.write("config.ru", <<~RUBY) unless File.exist?("config.ru")
      # frozen-string-literal: true
      require_relative "app"
      run App
    RUBY
    system "rackup", "-I", lib, "-r", "router_performance", "-r", "bundler/setup", "config.ru"
  end
end

desc "Checks that the app is working properly"
router_task check: :environment do
  RouterPerformance::Generator.each_route(:static) do |route, index|
    response = RouterPerformance::Proxy.get(route)
    expected = "#{index}:1:txt"
    unless response == expected
      abort "Unexpected response for #{route.inspect}: #{response.inspect} (expected #{expected.inspect})"
    end
  end
  puts "All routes returned expected responses"
end

desc "Measures a single scenario"
router_task measure: :environment do
  routes = RouterPerformance::Generator.routes(:static).keys
  proxy  = RouterPerformance::Proxy.new

  # some warmup
  routes.first(100).each { |route, _| proxy.get(route) }

  puts "allocated objects: #{$allocations}" if $allocations
  puts "load time (ms): #{($load_time * 1000).ceil}"
  
  scenarios = ENV["SCENARIO"]&.split(",") || %w[evenly 1% missing]

  case $router
  when "sinatra", "rails"
    repeats  = 1
    requests = 1000
  else
    repeats  = 3
    requests = 10_000
  end

  scenarios.each do |scenario|
    case scenario
    when "evenly"
      rps = proxy.measure(routes, requests, repeats:)
    when /^(\d+(?:\.\d+)?)%$/
      scenario = "hot #{$1}%"
      count = (routes.size * $1.to_f / 100.0).ceil
      hits = (100.0 / $1.to_f).ceil
      rps = proxy.measure(routes.first(count), requests, repeats:, hits:)
    when "missing"
      rps = proxy.measure(["/missing"], requests, repeats:, status: 404)
    else
      abort "Unknown scenario #{scenario.inspect}"
    end
    puts "#{scenario} (req/s): #{rps}"
  end
end

desc "Generates the report data and HTML visualization"
task report: :update do
  require "json"
  require "bundler"
  require "erb"

  relevant_gems = Set.new($routers + %w[rack])
  report = Time.now.utc.iso8601
  mkdir_p "reports/#{report}"

  info = {
    routers: $routers.to_h do |router|
      lock_file = File.expand_path("routers/#{router}/Gemfile.lock")
      versions = {}
      if File.exist?(lock_file)
        Bundler::LockfileParser.new(File.read(lock_file)).specs.each do |spec|
          next unless relevant_gems.include?(spec.name)
          versions[spec.name] = spec.version.to_s
        end
      end
      [ router, { versions: versions.sort.to_h } ]
    end,
    scenarios: {},
    system: {
      platform:            RUBY_PLATFORM,
      ruby_engine:         RUBY_ENGINE,
      ruby_engine_version: RUBY_ENGINE_VERSION,
      ruby_version:        RUBY_VERSION,
      yjit_enabled:        defined?(RubyVM::YJIT) ? RubyVM::YJIT.enabled? : false,
    }
  }

  route_counts = ENV["ROUTE_COUNTS"].to_s.split(",").map(&:to_i)

  if route_counts.empty?
    route_counts = [ 10, 100, 1000 ].flat_map { |b| 1.upto(9).map { |n| n*b } }
    route_counts << 10_000
  end

  data = {}

  $routers.each do |router|
    print "\e[1mMeasuring \e[1;32m#{router}\e[0m".ljust(40)
    route_counts.each do |count|
      print " #{count}"
      result = `rake measure ROUTER=#{router} ROUTE_COUNT=#{count}`
      abort "Failed to measure #{router}" unless $?.success?
      result.scan(/^(.+): (\d+)\n/) do |scenario, value|
        data[scenario] ||= {}
        data[scenario][count] ||= {}
        data[scenario][count][router] = value.to_i
      end
    end
    puts
  end

  data.each do |scenario, counts|
    file_name = scenario.downcase.sub(/\(.+$/, "").strip.gsub(/[\\\s]/, "-") + ".csv"
    info[:scenarios][scenario] = file_name

    content = ["routes", *$routers].join(",") + "\n"
    counts.sort.each do |count, routers|
      content += [count, *$routers.map { |router| routers.fetch(router) }].join(",") + "\n"
    end

    File.write("reports/#{report}/#{file_name}", content)
  end

  File.write("reports/#{report}/info.json", JSON.pretty_generate(info))

  scenarios_data = data.transform_values do |counts|
    counts.sort.map { |count, routers| { "routes" => count }.merge(routers) }
  end

  template = File.read(File.expand_path("lib/report_template.html.erb", __dir__))
  html = ERB.new(template).result_with_hash(
    data_json: JSON.generate({ timestamp: report, info:, scenarios: scenarios_data }),
    timestamp: report,
  )
  File.write("reports/#{report}/report.html", html)
  puts "Report generated in reports/#{report}"
end
