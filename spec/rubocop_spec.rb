require "json"
require "open3"

RSpec.describe "RuboCop::CLI" do
  def rubocop_report
    output, errors, status = Open3.capture3(
      "bundle", "exec", "rubocop", "--format", "json", "--stdin", "example.rb",
      stdin_data: "puts 1\n", chdir: File.expand_path("..", __dir__)
    )
    # 1 means offenses were found; anything else but 0 is a crash
    raise errors unless [0, 1].include?(status.exitstatus)

    JSON.parse(output)
  end

  it "loads the project plugins and inspects a Ruby file" do
    expect(rubocop_report.dig("summary", "inspected_file_count")).to eq(1)
  end
end
