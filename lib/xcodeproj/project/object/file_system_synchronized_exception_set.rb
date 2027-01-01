require 'xcodeproj/project/object_attributes'
require 'xcodeproj/project/object/helpers/groupable_helper'

module Xcodeproj
  class Project
    module Object
      # This class represents a file system synchronized build file exception set.
      class PBXFileSystemSynchronizedBuildFileExceptionSet < AbstractObject
        # @return [AbstractTarget] The target to which this exception set applies.
        #
        has_one :target, AbstractTarget

        # @return [Array<String>] The list of files in the group that are excluded from the target.
        #
        attribute :membership_exceptions, Array

        # @return [Array<String>] The list of public headers.
        #
        attribute :public_headers, Array

        # @return [Array<String>] The list of private headers.
        #
        attribute :private_headers, Array

        # @return [Hash] The files with specific compiler flags.
        #
        attribute :additional_compiler_flags_by_relative_path, Hash

        # @return [Hash] The files with on demand resource tags.
        #
        attribute :asset_tags_by_relative_path, Hash

        # @return [Hash] The files with specific attributes.
        #
        attribute :attributes_by_relative_path, Hash

        # @return [Hash] The files with a platform filter.
        #
        attribute :platform_filters_by_relative_path, Hash

        def display_name
          "Exceptions for \"#{GroupableHelper.parent(self).display_name}\" folder in \"#{target.name}\" target"
        end

        # Xcode writes only the class name below objectVersion 77.
        #
        def ascii_plist_annotation
          project.object_version.to_i < 77 ? " #{isa} " : super
        end

        # @note This override is necessary because the target references the
        #       group of this exception set.
        #
        # @see AbstractObject#to_tree_hash
        #
        def to_tree_hash
          hash = { 'displayName' => display_name, 'isa' => isa }
          simple_attributes.each do |attrb|
            value = attrb.get_value(self)
            hash[attrb.plist_name] = value if value
          end
          hash
        end

        # @note This is a no-op, because the target references the group of
        #       this exception set.
        #
        # @see AbstractObject#sort_recursively
        #
        def sort_recursively(_options = nil)
        end
      end

      # This class represents a file system synchronized group build phase membership exception set.
      class PBXFileSystemSynchronizedGroupBuildPhaseMembershipExceptionSet < AbstractObject
        # The names Xcode shows for build phases without a name.
        XCODE_PHASE_NAMES = {
          'PBXAppleScriptBuildPhase' => 'Compile AppleScript Files',
          'PBXCopyFilesBuildPhase' => 'Copy Files',
          'PBXFrameworksBuildPhase' => 'Link Binary With Libraries',
          'PBXResourcesBuildPhase' => 'Copy Bundle Resources',
          'PBXRezBuildPhase' => 'Build Carbon Resources',
          'PBXShellScriptBuildPhase' => 'Run Script',
          'PBXSourcesBuildPhase' => 'Compile Sources',
        }.freeze
        private_constant :XCODE_PHASE_NAMES

        # @return [AbstractBuildPhase] The build phase to which this exception set applies.
        #
        has_one :build_phase, AbstractBuildPhase

        # @return [Array<String>] The list of files in the group that are excluded from the build phase.
        #
        attribute :membership_exceptions, Array

        # @return [Hash] The files with specific attributes.
        #
        attribute :attributes_by_relative_path, Hash

        # @return [Hash] The files with a platform filter.
        #
        attribute :platform_filters_by_relative_path, Hash

        def display_name
          "Exceptions for \"#{GroupableHelper.parent(self).display_name}\" folder in \"#{build_phase.display_name}\" build phase"
        end

        # Xcode writes only the class name below objectVersion 77. This is not the display name, because predictable
        # UUIDs depend on that one.
        #
        def ascii_plist_annotation
          return " #{isa} " if project.object_version.to_i < 77

          phase_name = build_phase.name || XCODE_PHASE_NAMES[build_phase.isa] || build_phase.display_name
          phase_target = build_phase.referrers.grep(AbstractTarget).first
          comment = "Exceptions for \"#{GroupableHelper.parent(self).display_name}\" folder in \"#{phase_name}\" phase"
          comment += " from \"#{phase_target.name}\" target" if phase_target
          " #{comment} "
        end
      end
    end
  end
end
