# frozen_string_literal: true

require_relative "test_helper"

module PlasticFishes
  # Tests for the HTTP interface (HTML + API)
  class AppTest < Minitest::Test
    include Rack::Test::Methods

    def app
      App.app
    end

    def json
      RapidJSON.parse(last_response.body)
    end

    def fish_ids
      Fishes.new.all.map { |fish| fish[:id] }
    end

    def test_root_renders_the_home_page
      get "/"

      assert last_response.ok?
      assert_includes last_response.content_type, "text/html"
      assert_includes last_response.body, "Plastic Fishes"
      assert_includes last_response.body, "/api/fishes"
    end

    def test_serves_public_images
      get "/images/blue.png"

      assert last_response.ok?
      assert_includes last_response.content_type, "image/png"
    end

    def test_unknown_route_is_not_found
      get "/nope"

      assert_equal 404, last_response.status
    end

    def test_random_fish_redirects_to_a_fish_page
      get "/fishes/random"

      location = last_response.headers["Location"]

      assert_equal 302, last_response.status
      assert_match(%r{\A/fishes/[\w-]+\z}, location)
      assert_includes fish_ids, location.split("/").last
    end

    def test_fish_page_renders_the_fish
      get "/fishes/blue"

      assert last_response.ok?
      assert_includes last_response.headers["Cache-Control"], "public"
      assert_includes last_response.body, "Blue"
    end

    def test_unknown_fish_page_is_not_found
      get "/fishes/does-not-exist"

      assert_equal 404, last_response.status
      assert_equal({ "error" => "Fish not found" }, json)
    end

    def test_api_lists_every_fish
      get "/api/fishes"

      response = last_response
      body = json

      assert response.ok?
      assert_includes response.content_type, "application/json"
      assert_equal(fish_ids, body.map { |fish| fish["id"] })
    end

    def test_api_entries_include_a_name_for_every_fish
      get "/api/fishes"

      expected = Fishes.new.all.map { |fish| fish[:name] }

      assert_equal(expected, json.map { |fish| fish["name"] })
    end

    def test_api_random_fish_returns_a_known_fish
      get "/api/fishes/random"

      fish = json

      assert last_response.ok?
      assert_includes fish_ids, fish["id"]
      assert_equal "/api/fishes/#{fish["id"]}", fish["api_path"]
    end

    def test_api_returns_a_single_fish
      get "/api/fishes/blue"

      response = last_response
      fish = json

      assert response.ok?
      assert_includes response.content_type, "application/json"
      assert_includes response.headers["Cache-Control"], "max-age=36000"
      assert_equal "blue", fish["id"]
      assert_equal "Blue", fish["name"]
      assert_equal "/images/blue.png", fish["image_path"]
    end

    def test_api_unknown_fish_is_not_found
      get "/api/fishes/does-not-exist"

      assert_equal 404, last_response.status
      assert_includes last_response.content_type, "application/json"
      assert_equal({ "error" => "Fish not found" }, json)
    end
  end
end
