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
end
