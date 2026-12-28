# frozen_string_literal: true

require_relative "test_helper"

module PlasticFishes
  # Tests for the asset discovery logic
  class AssetsTest < Minitest::Test
    def test_file_paths_are_png_files_inside_public_images
      refute_empty Assets.file_paths

      Assets.file_paths.each do |path|
        assert path.end_with?(".png"), "expected #{path} to be a png file"
        assert_includes path, "/public/images/"
      end
    end

    def test_sanitize_filepath_strips_directories_and_extension
      assert_equal "blue", Assets.sanitize_filepath("/app/public/images/blue.png")
      assert_equal "full-pool-fishes", Assets.sanitize_filepath("/app/public/images/full-pool-fishes.png")
    end

    def test_filenames_are_sanitized_paths
      refute_empty Assets.filenames

      Assets.filenames.each do |filename|
        refute_includes filename, "/"
        refute_includes filename, ".png"
      end
    end

    def test_filenames_are_unique
      filenames = Assets.filenames
      assert_equal filenames.uniq, filenames
    end

    def test_known_fishes_are_discovered
      %w[blue red black white full-pool empty-pool].each do |name|
        assert_includes Assets.filenames, name
      end
    end

    def test_filenames_match_file_paths
      assert_equal Assets.file_paths.map { |path| Assets.sanitize_filepath(path) }, Assets.filenames
    end
  end
end
