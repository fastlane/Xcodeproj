require File.expand_path('../../spec_helper', __FILE__)

describe Xcodeproj::Command::Show do
  def show(*arguments)
    argv = CLAide::ARGV.new(['spec/fixtures/Sample Project/Cocoa Application.xcodeproj', *arguments])
    Xcodeproj::Command::Show.new(argv)
  end

  it 'accepts the documented formats, or none' do
    should.not.raise do
      show.validate!
      %w(hash tree_hash raw).each { |format| show("--format=#{format}").validate! }
    end
  end

  it 'raises for an unknown format' do
    should_raise_help 'Unknown format `invalid`' do
      show('--format=invalid').validate!
    end
  end
end
