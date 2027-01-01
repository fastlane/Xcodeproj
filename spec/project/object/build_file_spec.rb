require File.expand_path('../../../spec_helper', __FILE__)

module ProjectSpecs
  describe PBXBuildFile do
    before do
      @build_file = @project.new(PBXBuildFile)
    end

    describe 'In general' do
      it "doesn't provide default file settings" do
        @build_file.settings.should.be.nil
      end

      it 'returns the file reference' do
        @build_file.file_ref = @project.new(PBXFileReference)
        @build_file.file_ref.class.should == PBXFileReference
      end

      it 'accepts a group as a reference' do
        lambda { @build_file.file_ref = @project.new(PBXGroup) }.should.not.raise
      end

      it 'accepts a variant group and a version group as a reference' do
        lambda { @build_file.file_ref = @project.new(PBXVariantGroup) }.should.not.raise
        lambda { @build_file.file_ref = @project.new(XCVersionGroup) }.should.not.raise
      end
    end

    #-------------------------------------------------------------------------#

    describe 'AbstractObject Hooks' do
      it 'returns the display name of the Swift package if one is available' do
        product_ref = @project.new(XCSwiftPackageProductDependency)
        product_ref.product_name = 'SwiftPackage'
        @build_file.product_ref = product_ref
        @build_file.display_name.should == 'SwiftPackage'
      end

      it 'returns the display name of the file reference if one is available and Swift Package is not set' do
        file_ref = @project.new_file('Class.m')
        @build_file.file_ref = file_ref
        @build_file.display_name.should == 'Class.m'
      end

      it 'returns the class name as the display name if no file reference is associated' do
        @build_file.display_name.should == 'BuildFile'
      end

      it 'uses the full path of a file without a name in its comment, as Xcode does' do
        file_ref = @project.new_file('Classes/Class.m')
        file_ref.name = nil
        build_file = @project.new_target(:framework, 'App', :osx).source_build_phase.add_file_reference(file_ref)
        build_file.ascii_plist_annotation.should == ' Classes/Class.m in Sources '
        build_file.display_name.should == 'Class.m'
      end

      it 'is annotated with (null) as in Xcode if no file reference is associated' do
        @project.new_target(:framework, 'Framework', :osx).headers_build_phase.files << @build_file
        @build_file.ascii_plist_annotation.should == ' (null) in Headers '
      end

      it 'returns the pretty print representation' do
        @build_file.file_ref = @project.new_file('Class.m')
        @build_file.settings = {}
        @build_file.settings['COMPILER_FLAGS'] = '-Wno-format'
        @build_file.pretty_print.should == {
          'Class.m' => { 'COMPILER_FLAGS' => '-Wno-format' },
        }
      end

      it 'can be saved when two build phases share it' do
        target = @project.new_target(:framework, 'App', :osx)
        build_file = target.headers_build_phase.add_file_reference(@project.new_file('App.h'))
        copy_phase = target.new_copy_files_build_phase('Copy')
        copy_phase.files << build_file
        path = SpecHelper.temporary_directory + 'SharedBuildFile.xcodeproj'
        @project.save(path)

        target = Xcodeproj::Project.open(path).targets.first
        target.headers_build_phase.files.map(&:uuid).should == [build_file.uuid]
        target.copy_files_build_phases.first.files.map(&:uuid).should == [build_file.uuid]
        build_file.ascii_plist_annotation.should == ' App.h in Headers '
      end
    end

    #-------------------------------------------------------------------------#
  end
end
