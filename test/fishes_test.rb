# frozen_string_literal: true

require_relative "test_helper"

module PlasticFishes
  # Tests for the simulated database model
  class FishesTest < Minitest::Test
    def setup
      @fishes = Fishes.new
    end

    def test_all_returns_every_asset
      assert_equal Assets.filenames.sort, @fishes.all.map { |fish| fish[:id] }.sort
    end

    def test_find_returns_the_fish_for_a_known_id
      fish = @fishes.find("blue")

      refute_nil fish
      assert_equal "blue", fish[:id]
    end

    def test_find_returns_nil_for_an_unknown_id
      assert_nil @fishes.find("does-not-exist")
    end

    def test_include_reflects_known_ids
      assert @fishes.include?("blue")
      refute @fishes.include?("does-not-exist")
    end

    def test_random_returns_a_known_fish
      assert_includes @fishes.all, @fishes.random
    end

    def test_random_key_returns_a_known_id
      assert @fishes.include?(@fishes.random_key)
    end

    def test_every_fish_has_all_the_expected_fields
      expected_keys = %i[id name uuid number bigint text api_path web_path image_path created_at]

      @fishes.all.each do |fish|
        assert_equal expected_keys.sort, fish.keys.sort, "unexpected keys for #{fish[:id]}"
      end
    end

    def test_fish_id_matches_the_asset_filename
      @fishes.all.each do |fish|
        assert_includes Assets.filenames, fish[:id]
      end
    end

    def test_name_is_derived_from_the_id
      fish = @fishes.find("full-pool-fishes")

      assert_equal "Full pool fishes", fish[:name]
    end

    def test_paths_are_built_from_the_id
      fish = @fishes.find("blue")

      assert_equal "/api/fishes/blue", fish[:api_path]
      assert_equal "/fishes/blue", fish[:web_path]
      assert_equal "/images/blue.png", fish[:image_path]
    end

    def test_uuid_is_a_valid_uuid
      uuid = @fishes.find("blue")[:uuid]

      assert_match(/\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/, uuid)
    end

    def test_number_and_bigint_are_integers_within_range
      fish = @fishes.find("blue")

      assert_kind_of Integer, fish[:number]
      assert_operator fish[:number], :>=, 0
      assert_operator fish[:number], :<, 2**48

      assert_kind_of Integer, fish[:bigint]
      assert_operator fish[:bigint], :>=, 0
      assert_operator fish[:bigint], :<, 2**256
    end

    def test_text_is_a_twenty_word_sentence
      text = @fishes.find("blue")[:text]

      assert_equal 20, text.split.size
      assert_equal text.capitalize, text
    end

    def test_created_at_is_a_utc_timestamp
      created_at = Time.iso8601(@fishes.find("blue")[:created_at])

      assert_equal created_at.utc, created_at
    end
  end
end
