require "bigdecimal"
require "uri"

module Catalog
  class Attributes
    class Invalid < StandardError
      attr_reader :field

      def initialize(field)
        @field = field
        super(field.to_s)
      end
    end

    INT_RANGE = (-2_147_483_648..2_147_483_647)
    ID_RANGE = (1..9_223_372_036_854_775_807)
    DECIMAL_RANGE = (-9999.9..9999.9)
    MULTIPLIER_RANGE = (0.01..99.99)

    def initialize(body)
      @body = body
    end

    def pick(fields)
      fields.each_with_object({}) do |(field, type), result|
        next unless @body.key?(field.to_s)

        value = @body.fetch(field.to_s)
        raise Invalid.new(field) unless valid?(type, value)

        result[field] = value.is_a?(String) ? value.strip : value
      end
    end

    private

    def valid?(type, value)
      case type
      when :text then text?(value) && value.present?
      when :optional_text then value.nil? || text?(value)
      when :photo_url then value.nil? || photo_url?(value)
      when :texts then value.is_a?(Array) && value.all? { |entry| text?(entry) && entry.present? }
      when :boolean then value == true || value == false
      when :integer then value.is_a?(Integer) && INT_RANGE.cover?(value)
      when :optional_nonnegative_integer then value.nil? || (value.is_a?(Integer) && value >= 0 && INT_RANGE.cover?(value))
      when :decimal then decimal?(value, DECIMAL_RANGE)
      when :optional_nonnegative_decimal then value.nil? || decimal?(value, 0..DECIMAL_RANGE.end)
      when :multiplier then decimal?(value, MULTIPLIER_RANGE)
      when :id then id?(value)
      when :ids then value.is_a?(Array) && value.all? { |id| id?(id) } && value.uniq.size == value.size
      end
    end

    def text?(value)
      value.is_a?(String) && value.valid_encoding? && !value.include?("\0")
    end

    def id?(value)
      value.is_a?(Integer) && ID_RANGE.cover?(value)
    end

    def decimal?(value, range)
      return false unless value.is_a?(Numeric) || (value.is_a?(String) && value.match?(/\A-?\d+(?:\.\d+)?\z/))

      number = BigDecimal(value.to_s, exception: false)
      number&.finite? && range.cover?(number)
    end

    def photo_url?(value)
      return false unless text?(value)

      url = URI.parse(value.strip)
      (url.is_a?(URI::HTTP) && url.host.present?) ||
        (url.scheme.nil? && url.host.nil? && url.path&.start_with?("/") && !value.strip.start_with?("//"))
    rescue URI::InvalidURIError
      false
    end
  end
end
