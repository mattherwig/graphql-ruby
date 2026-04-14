# frozen_string_literal: true
require "spec_helper"

describe GraphQL::Types::ISO8601Date do
  module DateTest
    class DateObject < GraphQL::Schema::Object
      field :year, Integer, null: false
      field :month, Integer, null: false
      field :day, Integer, null: false
      field :iso8601, GraphQL::Types::ISO8601Date, null: false, method: :itself
    end

    class Query < GraphQL::Schema::Object
      field :parse_date, DateObject do
        argument :date, GraphQL::Types::ISO8601Date
      end

      field :parse_date_optional, DateObject do
        argument :date, GraphQL::Types::ISO8601Date, required: false
      end

      field :parse_date_time, DateObject do
        argument :date, GraphQL::Types::ISO8601Date
      end

      field :parse_date_string, DateObject do
        argument :date, GraphQL::Types::ISO8601Date
      end

      field :parse_date_time_string, DateObject do
        argument :date, GraphQL::Types::ISO8601Date
      end

      field :serialize_date_default_argument, DateObject do
        argument(
          :date,
          GraphQL::Types::ISO8601Date,
          required: false,
          default_value: Date.today
          )
      end

      field :serialize_date_time_default_argument, DateObject do
        argument(
          :date,
          GraphQL::Types::ISO8601Date,
          required: false,
          default_value: DateTime.now
          )
      end

      field :serialize_time_default_argument, DateObject do
        argument(
          :date,
          GraphQL::Types::ISO8601Date,
          required: false,
          default_value: Time.now
          )
      end

      field :serialize_string_default_argument, DateObject do
        argument(
          :date,
          GraphQL::Types::ISO8601Date,
          required: false,
          default_value: '1951-09-23'
          )
      end

      def parse_date(date:)
        # Resolve a Date object
        Date.parse(date.iso8601)
      end

      def parse_date_optional(date:)
        return unless date

        Date.parse(date.iso8601)
      end

      def parse_date_time(date:)
        # Resolve a DateTime object
        DateTime.parse(date.iso8601)
      end

      def parse_date_string(date:)
        # Resolve a Date string
        Date.parse(date.iso8601).iso8601
      end

      def parse_date_time_string(date:)
        # Resolve a DateTime string
        DateTime.parse(date.iso8601).iso8601
      end

      def serialize_date_default_argument(date:)
        date
      end

      def serialize_date_time_default_argument(date:)
        date
      end

      def serialize_time_default_argument(date:)
        date
      end

      def serialize_string_default_argument(date:)
        date
      end
    end

    class Schema < GraphQL::Schema
      query(Query)

      def self.type_error(err, ctx)
        if ctx[:raise_type_error]
          raise GraphQL::ExecutionError, "A type error was raised: #{err}"
        else
          super
        end
      end
    end
  end


  describe "as an input" do

    def parse_date(date_str, context: {})
      query_str = <<-GRAPHQL
      query($date: ISO8601Date!){
        parseDate(date: $date) {
          year
          month
          day
        }
      }
      GRAPHQL
      full_res = DateTest::Schema.execute(query_str, context: context, variables: { date: date_str })
      full_res["errors"] || full_res["data"]["parseDate"]
    end

    it "parses valid dates" do
      res = parse_date("2018-06-07")
      expected_res = {
        "year" => 2018,
        "month" => 6,
        "day" => 7,
      }
      assert_equal(expected_res, res)
    end

    it "adds an error for invalid dates" do
      expected_errors = ["Variable $date of type ISO8601Date! was provided invalid value"]

      assert_equal expected_errors, parse_date("2018-26-07").map { |e| e["message"] }
      assert_equal expected_errors, parse_date("xyz").map { |e| e["message"] }
      assert_equal expected_errors, parse_date(nil).map { |e| e["message"] }
      assert_equal expected_errors, parse_date([1, 2, 3]).map { |e| e["message"] }
      assert_equal "A type error was raised: Date cannot be parsed: blah. \nDate must be able to be parsed as a Ruby Date object.", parse_date("blah", context: { raise_type_error: true })[0]["extensions"]["problems"][0]["explanation"].strip
      assert_equal "Could not coerce value \"blah\" to ISO8601Date", parse_date("blah", context: { raise_type_error: false })[0]["extensions"]["problems"][0]["explanation"]
    end

    it "handles array inputs gracefully" do
      query_str = <<-GRAPHQL
        {
          parseDate(date: ["A", "B", "C"]) {
            year
          }
        }
      GRAPHQL

      res = DateTest::Schema.execute(query_str)
      expected_message = "Argument 'date' on Field 'parseDate' has an invalid value ([\"A\", \"B\", \"C\"]). Expected type 'ISO8601Date!'."
      assert_equal expected_message, res["errors"].first["message"]
    end

    it "handles null gracefully" do
      query_str = <<-GRAPHQL
        {
          parseDateOptional(date: null) {
            year
          }
        }
      GRAPHQL

      res = DateTest::Schema.execute(query_str)
      expected_res = {
        "parseDateOptional" => nil
      }
      assert_equal(expected_res, res["data"])
      assert_nil(res["errors"])

      res = DateTest::Schema.execute(query_str, context: { raise_type_error: true })
      expected_res = {
        "parseDateOptional" => nil
      }
      assert_equal(expected_res, res["data"])
      assert_nil(res["errors"])
    end
  end

  describe "as an argument default value" do

    it 'serializes a Date object as an ISO8601 Date string' do
      query_str = <<-GRAPHQL
      query {
        serializeDateDefaultArgument {
          iso8601
        }
      }
      GRAPHQL
      full_res = DateTest::Schema.execute(query_str)

      date_str = Date.today.iso8601
      assert_equal date_str, full_res["data"]["serializeDateDefaultArgument"]["iso8601"]
    end

    it 'serializes a DateTime object as an ISO8601 Date string' do
      query_str = <<-GRAPHQL
      query {
        serializeDateTimeDefaultArgument {
          iso8601
        }
      }
      GRAPHQL
      full_res = DateTest::Schema.execute(query_str)

      date_str = DateTime.now.to_date.iso8601
      assert_equal date_str, full_res["data"]["serializeDateTimeDefaultArgument"]["iso8601"]
    end

    it 'serializes a Time object as an ISO8601 Date string' do
      query_str = <<-GRAPHQL
      query {
        serializeTimeDefaultArgument {
          iso8601
        }
      }
      GRAPHQL
      full_res = DateTest::Schema.execute(query_str)

      date_str = Time.new.to_date.iso8601
      assert_equal date_str, full_res["data"]["serializeTimeDefaultArgument"]["iso8601"]
    end

    it 'serializes a string object as an ISO8601 Date string' do
      query_str = <<-GRAPHQL
      query {
        serializeStringDefaultArgument {
          iso8601
        }
      }
      GRAPHQL
      full_res = DateTest::Schema.execute(query_str)

      date_str = '1951-09-23'
      assert_equal date_str, full_res["data"]["serializeStringDefaultArgument"]["iso8601"]
    end
  end

  describe "as an output" do
    let(:date_str) { "2010-02-02" }
    let(:query_str) do
      <<-GRAPHQL
      query($date: ISO8601Date!){
        parseDate(date: $date) {
          iso8601
        }
        parseDateTime(date: $date) {
          iso8601
        }
        parseDateString(date: $date) {
          iso8601
        }
        parseDateTimeString(date: $date) {
          iso8601
        }
      }
      GRAPHQL
    end
    let(:full_res) { DateTest::Schema.execute(query_str, variables: { date: date_str }) }

    it 'serializes a Date object as an ISO8601 Date string' do
      assert_equal date_str, full_res["data"]["parseDate"]["iso8601"]
    end

    it 'serializes a DateTime object as an ISO8601 Date string' do
      assert_equal date_str, full_res["data"]["parseDateTime"]["iso8601"]
    end

    it 'serializes a Date string as an ISO8601 Date string' do
      assert_equal date_str, full_res["data"]["parseDateString"]["iso8601"]
    end

    it 'serializes a DateTime string as an ISO8601 Date string' do
      assert_equal date_str, full_res["data"]["parseDateTimeString"]["iso8601"]
    end
  end

  describe "coerce_result timezone handling" do
    # The core issue: coerce_result does Date.parse(value.to_s).iso8601
    # This stringifies the value, then re-parses it — discarding any timezone
    # info and just grabbing whatever date appears in the string representation.
    #
    # The extreme case: 12:30 AM UTC on April 15th is still April 14th in
    # US Pacific (-07:00). But coerce_result returns "2026-04-15" because
    # it takes the UTC date, not the date in the value's timezone.

    it "returns the wrong date for a DateTime just past midnight UTC that is the previous day in a western timezone" do
      # 12:30 AM UTC on April 15 = 5:30 PM Pacific on April 14
      utc_datetime = DateTime.new(2026, 4, 15, 0, 30, 0, '+00:00')

      result = GraphQL::Types::ISO8601Date.coerce_result(utc_datetime, nil)

      # coerce_result returns "2026-04-15" (the UTC date)
      # but if this datetime represents a due date in Pacific time,
      # the correct answer would be "2026-04-14"
      assert_equal "2026-04-15", result, "coerce_result uses the UTC date, not the timezone-aware date"

      # This is what the result SHOULD be if timezone were respected:
      pacific_date = DateTime.new(2026, 4, 15, 0, 30, 0, '+00:00').new_offset('-07:00').to_date.iso8601
      assert_equal "2026-04-14", pacific_date, "the same moment in Pacific time is April 14"

      # Proving the bug: the two dates differ
      refute_equal pacific_date, result,
        "coerce_result ignores timezone — returns April 15 (UTC) instead of April 14 (Pacific)"
    end

    it "returns the wrong date for a Time just past midnight UTC" do
      # Same scenario with a Ruby Time object
      utc_time = Time.new(2026, 4, 15, 0, 30, 0, "+00:00")

      result = GraphQL::Types::ISO8601Date.coerce_result(utc_time, nil)

      # Gets "2026-04-15" from the UTC representation
      assert_equal "2026-04-15", result

      # But in Pacific time (-07:00), this is still April 14
      pacific_time = utc_time.getlocal("-07:00")
      assert_equal 14, pacific_time.day, "in Pacific time, it's still April 14"
    end

    it "silently discards timezone offset from DateTime with explicit offset" do
      # A DateTime explicitly set to Pacific time (-07:00), 11:30 PM on April 14
      pacific_datetime = DateTime.new(2026, 4, 14, 23, 30, 0, '-07:00')

      result = GraphQL::Types::ISO8601Date.coerce_result(pacific_datetime, nil)

      # DateTime#to_s includes the offset: "2026-04-14T23:30:00-07:00"
      # Date.parse correctly gets April 14 here — BUT only because to_s
      # happens to include the local date. The offset is still discarded.
      assert_equal "2026-04-14", result

      # Now convert that same moment to UTC — it becomes April 15
      utc_equivalent = pacific_datetime.new_offset('+00:00')
      utc_result = GraphQL::Types::ISO8601Date.coerce_result(utc_equivalent, nil)

      # Same moment in time, different date output!
      assert_equal "2026-04-15", utc_result,
        "the same instant in UTC gives a different date than in Pacific"

      # This proves the bug: coerce_result is not deterministic for a given
      # instant — the output depends on which timezone the object happens
      # to be represented in.
      refute_equal result, utc_result,
        "SAME moment in time produces DIFFERENT dates depending on timezone representation"
    end

    it "does not call .to_date which would preserve timezone" do
      # If coerce_result used value.to_date.iso8601 instead of Date.parse(value.to_s).iso8601,
      # it would at least be consistent (DateTime#to_date respects the offset).
      pacific_dt = DateTime.new(2026, 4, 14, 23, 30, 0, '-07:00')
      utc_dt = pacific_dt.new_offset('+00:00')  # same moment, now April 15 in UTC

      # .to_date preserves the offset's date
      assert_equal Date.new(2026, 4, 14), pacific_dt.to_date
      assert_equal Date.new(2026, 4, 15), utc_dt.to_date

      # Current coerce_result goes through to_s -> Date.parse, which also gets
      # the string's date — in this case it matches .to_date by coincidence.
      # The real problem is with Time objects and ActiveSupport::TimeWithZone
      # where to_s formats differently than iso8601.
      current_result = GraphQL::Types::ISO8601Date.coerce_result(utc_dt, nil)
      to_date_result = utc_dt.to_date.iso8601

      # Both give "2026-04-15" for UTC — the issue is that neither approach
      # knows the "intended" timezone. The fix must happen at the resolver level.
      assert_equal to_date_result, current_result
    end
  end

  describe "structure" do
    it "is in introspection" do
      introspection_res = DateTest::Schema.execute <<-GRAPHQL
      {
        __type(name: "ISO8601Date") {
          name
          kind
        }
      }
      GRAPHQL

      expected_res = { "name" => "ISO8601Date", "kind" => "SCALAR"}
      assert_graphql_equal expected_res, introspection_res["data"]["__type"]
    end
  end
end
