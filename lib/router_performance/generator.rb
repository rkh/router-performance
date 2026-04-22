# frozen-string-literal: true

module RouterPerformance
  class Generator
    attr_reader :tree

    def self.instance         = @instance ||= new(size)
    def self.size             = Integer(ENV.fetch("ROUTE_COUNT") { raise "missing ROUTE_COUNT environment variable" })
    def self.each_route(...)  = instance.each_route(...)
    def self.each_branch(...) = instance.each_branch(...)
    def self.routes(...)      = instance.routes(...)

    def initialize(size)
      @tree   = {}
      @first  = "aaa"
      @second = "`"

      size.times do |index|
        if @second == "z"
          @first  = @first.next
          @second = "a"
        else
          @second = @second.next
        end

        @tree[@first] ||= {}
        @tree[@first][@second] = index
      end
    end

    def each_route(style = :rails)
      return enum_for(:each_route, style) unless block_given?
      @tree.each do |first, seconds|
        seconds.each do |second, index|
          yield format_route(style, first, second), index
        end
      end
    end

    def each_branch(&) = @tree.each(&)
    def routes(style) = each_route(style).to_h

    private

    def format_route(style, first, second)
      case style
      when :sinatra, :grape then "/segment-#{first}/:#{first}_id/segment-#{second}/:id(-:slug)?(.:format)?"
      when :hanami, :rails  then "/segment-#{first}/:#{first}_id/segment-#{second}/:id(-:slug)(.:format)"
      when :static          then "/segment-#{first}/1/segment-#{second}/1-slug.txt"
      else
        raise ArgumentError, "unknown style #{style.inspect}"
      end
    end
  end
end
