require 'set'

module Xcodeproj
  module Helper
    class TargetDiff
      attr_reader :project, :target1, :target2

      def initialize(project, target1_name, target2_name)
        @project = project
        unless @target1 = @project.targets.find { |target| target.name == target1_name }
          raise ArgumentError, "Target 1 by name `#{target1_name}' not found in the project."
        end
        unless @target2 = @project.targets.find { |target| target.name == target2_name }
          raise ArgumentError, "Target 1 by name `#{target2_name}' not found in the project."
        end
      end

      # @return [Array<PBXBuildFile>] A list of source files (that will be
      #         compiled) which are in ‘target 2’ but not in ‘target 1’. The
      #         list is sorted by file path.
      #
      def new_source_build_files
        new = @target2.source_build_phase.files.reject do |target2_build_file|
          @target1.source_build_phase.files.any? do |target1_build_file|
            target1_build_file.file_ref.path == target2_build_file.file_ref.path
          end
        end
        new.sort_by { |build_file| build_file.file_ref.path }
      end

      # @return [Array<PBXBuildFile>] Files added to Copy Bundle Resources in
      #         target 2, sorted by path or by name for localized groups.
      #
      def new_resource_build_files
        existing = resource_files(target1).to_set { |file| resource_key(file.file_ref) }
        added = resource_files(target2).reject { |file| existing.include?(resource_key(file.file_ref)) }
        added.sort_by { |file| file.file_ref.path || file.display_name }
      end

      private

      def resource_files(target)
        # The resources_build_phase accessor creates a phase if one is missing.
        target.build_phases.grep(Project::Object::PBXResourcesBuildPhase).flat_map(&:files).select(&:file_ref)
      end

      def resource_key(ref)
        # Variant groups often have a name but no path. File paths, on the
        # other hand, can be relative to different groups in the project.
        return ref.path || ref.display_name unless ref.respond_to?(:real_path)

        ref.path ? ref.real_path : ref.hierarchy_path
      end
    end
  end
end
