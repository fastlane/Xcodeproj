module Xcodeproj
  class Command
    class TargetDiff < Command
      self.summary = 'Shows sources and bundle resources added in the second target'

      def self.options
        [
          ['--project=PATH', 'The Xcode project document to use.'],
        ].concat(super)
      end

      self.arguments = [
        CLAide::Argument.new('TARGET1', true),
        CLAide::Argument.new('TARGET2', true),
      ]

      def initialize(argv)
        @target1 = argv.shift_argument
        @target2 = argv.shift_argument
        self.xcodeproj_path = argv.option('project')
        super
      end

      def validate!
        super
        open_project!
      end

      def run
        require 'yaml'
        differ = Helper::TargetDiff.new(xcodeproj, @target1, @target2)
        added = differ.new_source_build_files + differ.new_resource_build_files
        files = added.map do |build_file|
          {
            'Name' => build_file.file_ref.name,
            'Path' => build_file.file_ref.path,
            'Build settings' => build_file.settings
          }
        end
        puts files.to_yaml
      end
    end
  end
end
