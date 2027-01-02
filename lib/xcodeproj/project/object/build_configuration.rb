require 'xcodeproj/project/object/file_system_synchronized_root_group'

module Xcodeproj
  class Project
    module Object
      # Encapsulates the information a specific build configuration referenced
      # by a {XCConfigurationList} which in turn might be referenced by a
      # {PBXProject} or a {PBXNativeTarget}.
      #
      class XCBuildConfiguration < AbstractObject
        # @!group Attributes

        # @return [String] the name of the configuration.
        #
        attribute :name, String

        # @return [Hash] the build settings to use for building the target.
        #
        attribute :build_settings, Hash, {}

        # @return [PBXFileReference] an optional file reference to a
        #         configuration file (`.xcconfig`).
        #
        has_one :base_configuration_reference, PBXFileReference

        # @return [PBXFileSystemSynchronizedRootGroup] an optional reference to a group
        #         synchronized with the file system that contains a configuration file (`.xcconfig`).
        #
        # @note   the configuration file relative path must be provided in `base_configuration_reference_relative_path`
        #
        has_one :base_configuration_reference_anchor, PBXFileSystemSynchronizedRootGroup

        # @return [String] the relative path of a configuration file (`.xcconfig`)
        #         inside a group synchronized with the file system.
        #
        # @note   the configuration file group must be provided in `base_configuration_reference_anchor`
        #
        attribute :base_configuration_reference_relative_path, String

        public

        # @!group AbstractObject Hooks
        #---------------------------------------------------------------------#

        # @return [Hash{String => Hash}] A hash suitable to display the object
        #         to the user.
        #
        def pretty_print_value
          data = {}
          data['Build Settings'] = sorted_build_settings
          if base_configuration_reference
            data['Base Configuration'] = base_configuration_reference.pretty_print
          end
          { name => data }
        end
        private :pretty_print_value

        def to_hash_as(method = :to_hash)
          super.tap do |hash|
            normalize_array_settings(hash['buildSettings'])
          end
        end

        # Sorts the build settings. Valid only in Ruby > 1.9.2 because in
        # previous versions the hash are not sorted.
        #
        # @return [void]
        #
        def sort(_options = nil)
          self.build_settings = sorted_build_settings
        end

        # @return [Boolean] Whether this configuration is configured for
        #         debugging.
        #
        def debug?
          gcc_preprocessor_definitions = resolve_build_setting('GCC_PREPROCESSOR_DEFINITIONS')
          gcc_preprocessor_definitions && gcc_preprocessor_definitions.include?('DEBUG=1')
        end

        # @return [Symbol] The symbolic type of this configuration, either
        #         `:debug` or `:release`.
        #
        def type
          debug? ? :debug : :release
        end

        # @!group Helpers
        #---------------------------------------------------------------------#

        # Gets the value for the given build setting considering any configuration
        # file present and resolving inheritance between them. It also takes in
        # consideration environment variables.
        #
        # @param [String] key
        #        the key of the build setting.
        #
        # @param [PBXNativeTarget] root_target
        #        the target whose settings are used for the references to other settings.
        #
        # @return [String] The value of the build setting
        #
        def resolve_build_setting(key, root_target = nil, _previous_key = nil)
          root_configuration = (root_target && root_target.build_configuration_list[name]) || self
          resolve_setting_in_levels(key, root_configuration.setting_levels, key => setting_levels.size)
        end

        protected

        # @return [Array<Hash, ENV>] the sources of build settings, each one overriding the previous ones.
        #
        def setting_levels
          project_configuration = project.build_configuration_list[name]
          project_configuration = nil if equal?(project_configuration)
          defaults = {
            'CONFIGURATION' => name,
            'SRCROOT' => project.project_dir.to_s,
          }
          inherited_levels = project_configuration ? project_configuration.setting_levels[0...-1] : [defaults]
          inherited_levels + [config, build_settings, ENV]
        end

        #---------------------------------------------------------------------#

        private

        VARIABLE_NAME_PATTERN =
          '( # capture block
            [_a-zA-Z0-9]+? # non-greedy lookup for everything contained in this list
          )'.freeze
        private_constant :VARIABLE_NAME_PATTERN

        CAPTURE_VARIABLE_IN_BUILD_CONFIG = /
            \$ # matches dollar sign literally
            (?: # non-capturing group
              [{] # matches a single character on this list
                #{VARIABLE_NAME_PATTERN}
                (?::default=([^(){}:$]*))? # the value to use if the variable is empty
              [}] # matches a single character on this list
              | # or
              [(] # matches a single character on this list
                #{VARIABLE_NAME_PATTERN}
                (?::default=([^(){}:$]*))? # the value to use if the variable is empty
              [)] # matches a single character on this list
              | # or
              (?<![$\\]\$)([_a-zA-Z][_a-zA-Z0-9]*)(?![_a-zA-Z0-9.]) # a name alone: Xcode reads a dot as part of it
            )
          /x
        private_constant :CAPTURE_VARIABLE_IN_BUILD_CONFIG

        def expand_build_setting(build_setting_value, config_value)
          if build_setting_value.is_a?(Array) && config_value.is_a?(String)
            config_value = split_build_setting_array_to_string(config_value)
          elsif build_setting_value.is_a?(String) && config_value.is_a?(Array)
            build_setting_value = split_build_setting_array_to_string(build_setting_value)
          end

          default = build_setting_value.is_a?(String) ? '' : []
          inherited = config_value || default

          return build_setting_value.gsub(Regexp.union(Constants::INHERITED_KEYWORDS), inherited) if build_setting_value.is_a? String
          build_setting_value.flat_map { |value| Constants::INHERITED_KEYWORDS.include?(value) ? inherited : value }
        end

        # Like Xcode, resolves a reference to a setting that is already being resolved with the levels below the one
        # where it was found. This also ends all loops between settings.
        #
        # @param [Hash{String => Integer}] limits
        #        the number of levels that can be used, for the settings being resolved.
        #
        def resolve_setting_in_levels(key, levels, limits)
          level = levels.first(limits.fetch(key, levels.size)).rindex { |settings| settings[key] }
          return unless level

          limits = limits.merge(key => level)
          value = resolve_references(key, levels[level][key], levels, limits)
          expand_build_setting(value, resolve_setting_in_levels(key, levels, limits))
        end

        def resolve_references(key, value, levels, limits)
          case value
          when Array
            return value.map { |v| resolve_references(key, v, levels, limits) }
          when String
            # we know how to resolve strings!
            nil
          else
            raise ArgumentError, "Settings values can only be nil, string, or array, got #{value.inspect} for #{key}"
          end

          resolved = value.gsub(CAPTURE_VARIABLE_IN_BUILD_CONFIG) do |reference|
            match = Regexp.last_match
            variable = match[1] || match[3] || match[5]
            default = match[2] || match[4]
            variable = key if variable == 'inherited'
            # this is handled separately, after resolving all other variable references
            next '$(inherited)' if variable == key && default.nil?

            variable_value = Array(resolve_setting_in_levels(variable, levels, limits)).join(' ')
            next default if default && variable_value.empty?
            # Xcode leaves a name alone as is if there is no such setting
            next reference if match[5] && levels.none? { |settings| settings[variable] }
            variable_value
          end
          # the name of a variable can itself contain variables
          resolved == value ? value : resolve_references(key, resolved, levels, limits)
        end

        def sorted_build_settings
          sorted = {}
          build_settings.keys.sort.each do |key|
            sorted[key] = build_settings[key]
          end
          sorted
        end

        def normalize_array_settings(settings)
          return unless settings

          array_settings = BuildSettingsArraySettingsByObjectVersion[project.object_version]

          settings.keys.each do |key|
            next unless value = settings[key]
            stripped_key = key.sub(/\[[^\]]+\]$/, '')
            case value
            when String
              next unless array_settings.include?(stripped_key)
              array_value = split_build_setting_array_to_string(value)
              # Only when Xcode, which joins the values with a space, reads back the same string.
              next unless array_value.size > 1 && array_value.join(' ') == value
              settings[key] = array_value
            when Array
              next if value.size > 1 && array_settings.include?(stripped_key)
              settings[key] = value.join(' ')
            end
          end
        end

        def split_build_setting_array_to_string(string)
          regexp = / *((['"]?).*?[^\\]\2)(?=( |\z))/
          string.scan(regexp).map(&:first)
        end

        def config
          return {} unless base_configuration_reference_real_path
          @config ||=
            if base_configuration_reference_real_path.exist?
              Xcodeproj::Config.new(base_configuration_reference_real_path).to_hash.tap do |hash|
                normalize_array_settings(hash)
              end
            else
              {}
            end
        end

        def base_configuration_reference_real_path
          if base_configuration_reference
            base_configuration_reference.real_path
          elsif base_configuration_reference_anchor && base_configuration_reference_relative_path
            base_configuration_reference_anchor.real_path + base_configuration_reference_relative_path
          end
        end

        #---------------------------------------------------------------------#
      end
    end
  end
end

require 'xcodeproj/project/object/helpers/build_settings_array_settings_by_object_version'
