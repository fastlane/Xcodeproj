require File.expand_path('../../../spec_helper', __FILE__)

module ProjectSpecs
  describe PBXFileSystemSynchronizedBuildFileExceptionSet do
    before do
      @exception_set = @project.new(PBXFileSystemSynchronizedBuildFileExceptionSet)
    end

    describe 'with the target that uses its group' do
      before do
        @target = @project.new_target(:application, 'App', :ios)
        group = @project.new(PBXFileSystemSynchronizedRootGroup)
        group.path = 'App'
        @project.main_group << group
        @target.file_system_synchronized_groups << group
        group.exceptions << @exception_set
        @exception_set.target = @target
        @exception_set.membership_exceptions = ['Info.plist']
      end

      it 'can be converted to a tree hash' do
        group = @project.to_tree_hash['rootObject']['targets'].first['fileSystemSynchronizedGroups'].first
        group['exceptions'].should == [{
          'displayName' => 'Exceptions for "App" folder in "App" target',
          'isa' => 'PBXFileSystemSynchronizedBuildFileExceptionSet',
          'membershipExceptions' => ['Info.plist'],
        }]
      end

      it 'can be sorted and get predictable UUIDs' do
        @project.sort
        @project.predictabilize_uuids
        uuids = @project.objects.map(&:uuid)
        @project.predictabilize_uuids
        @project.objects.map(&:uuid).should == uuids
        @exception_set.target.should == @target
      end
    end

    it 'supports serializing asset tags by relative path' do
      @exception_set.asset_tags_by_relative_path = {
        'Demo Content.localized' => ['featured-videos'],
      }

      @exception_set.to_hash['assetTagsByRelativePath'].should == {
        'Demo Content.localized' => ['featured-videos'],
      }
    end

    it 'supports deserializing asset tags by relative path from plist data' do
      uuid = 'F00BA4F00BA4F00BA4F00BA4'
      exception_set = PBXFileSystemSynchronizedBuildFileExceptionSet.new(@project, uuid)
      objects_by_uuid_plist = {
        uuid => {
          'isa' => 'PBXFileSystemSynchronizedBuildFileExceptionSet',
          'assetTagsByRelativePath' => {
            'Demo Content.localized' => ['featured-videos'],
          },
        },
      }

      UI.expects(:warn).never
      exception_set.configure_with_plist(objects_by_uuid_plist)

      exception_set.asset_tags_by_relative_path.should == {
        'Demo Content.localized' => ['featured-videos'],
      }
    end
  end

  describe PBXFileSystemSynchronizedGroupBuildPhaseMembershipExceptionSet do
    it 'has a display name when its build phase has no name' do
      group = @project.new(PBXFileSystemSynchronizedRootGroup)
      group.path = 'Src'
      set = @project.new(PBXFileSystemSynchronizedGroupBuildPhaseMembershipExceptionSet)
      group.exceptions << set
      set.build_phase = @project.new(PBXSourcesBuildPhase)
      set.display_name.should == 'Exceptions for "Src" folder in "Sources" build phase'
    end

    it 'keeps the attributes of its files' do
      attributes = { 'a.h' => ['Public'] }
      plist = { 'F00BA4' => { 'isa' => 'PBXFileSystemSynchronizedGroupBuildPhaseMembershipExceptionSet', 'attributesByRelativePath' => attributes } }
      set = PBXFileSystemSynchronizedGroupBuildPhaseMembershipExceptionSet.new(@project, 'F00BA4')
      set.configure_with_plist(plist)
      set.to_hash['attributesByRelativePath'].should == attributes
    end
  end

  describe 'The comments of exception sets' do
    before do
      @target = @project.new_target(:application, 'App', :ios)
      @group = @project.new(PBXFileSystemSynchronizedRootGroup)
      @group.path = 'Src'
      @project.main_group << @group
    end

    def phase_set(phase)
      set = @project.new(PBXFileSystemSynchronizedGroupBuildPhaseMembershipExceptionSet)
      @group.exceptions << set
      set.build_phase = phase
      set
    end

    it 'describe the exception from objectVersion 77, as in Xcode' do
      @project.stubs(:object_version).returns('77')
      set = @project.new(PBXFileSystemSynchronizedBuildFileExceptionSet)
      @group.exceptions << set
      set.target = @target
      set.ascii_plist_annotation.should == ' Exceptions for "Src" folder in "App" target '
      {
        @target.new_copy_files_build_phase('Embed') => 'Embed',
        @target.new_copy_files_build_phase => 'Copy Files',
        @target.resources_build_phase => 'Copy Bundle Resources',
        @target.frameworks_build_phase => 'Link Binary With Libraries',
        @target.headers_build_phase => 'Headers',
        @target.source_build_phase => 'Compile Sources',
      }.each do |phase, name|
        phase_set(phase).ascii_plist_annotation.should == %( Exceptions for "Src" folder in "#{name}" phase from "App" target )
      end
    end

    it 'are the class names below objectVersion 77, as in Xcode' do
      @project.stubs(:object_version).returns('73')
      set = @project.new(PBXFileSystemSynchronizedBuildFileExceptionSet)
      set.ascii_plist_annotation.should == ' PBXFileSystemSynchronizedBuildFileExceptionSet '
      phase_set(@target.source_build_phase).ascii_plist_annotation.should == ' PBXFileSystemSynchronizedGroupBuildPhaseMembershipExceptionSet '
    end
  end
end
