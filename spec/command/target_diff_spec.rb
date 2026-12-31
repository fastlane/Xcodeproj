require File.expand_path('../spec_helper', __dir__)
require 'yaml'

module ProjectSpecs
  describe Xcodeproj::Command::TargetDiff do
    extend SpecHelper::TemporaryDirectory

    it 'reports new bundle resources after sources in the same YAML format' do
      first = @project.new_target(:application, 'First', :ios)
      second = @project.new_target(:application, 'Second', :ios)
      shared = @project.new_file('Shared.png')
      first.add_resources([shared])
      second.add_file_references([@project.new_file('Source.m')])
      second.add_resources([shared, @project.new_file('Extra.png')])
      second.resources_build_phase.files.last.settings = { 'ASSET_TAGS' => ['level1'] }
      path = temporary_directory.join('Example Project.xcodeproj')
      @project.save(path)

      command = Xcodeproj::Command.parse(['target-diff', 'First', 'Second', "--project=#{path}"])
      command.validate!
      expected = [
        { 'Name' => nil, 'Path' => 'Source.m', 'Build settings' => nil },
        { 'Name' => nil, 'Path' => 'Extra.png', 'Build settings' => { 'ASSET_TAGS' => ['level1'] } },
      ]
      command.expects(:puts).with(expected.to_yaml)
      command.run
    end
  end
end
