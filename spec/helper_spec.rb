require File.expand_path('spec_helper', __dir__)

module ProjectSpecs
  describe Xcodeproj::Helper::TargetDiff do
    before do
      @target1 = @project.new_target(:static_library, 'Target 1', :ios)
      @target1.add_file_references([@project.new_file('/file/1')])

      @target2 = @project.new_target(:static_library, 'Target 2', :ios)
      @target2.add_file_references(%w[/file/1 /file/3 /file/2].map { |path| @project.new_file(path) })

      @differ = Xcodeproj::Helper::TargetDiff.new(@project, 'Target 1', 'Target 2')
    end

    it 'initalizes with a project and the targets to diff' do
      @differ.project.should.eql @project
      @differ.target1.should == @target1
      @differ.target2.should == @target2
    end

    it 'lists source build files that have been added in target 2, sorted by path' do
      @differ.new_source_build_files.should == @target2.source_build_phase.files.last(2).reverse
    end

    it 'lists only added resources, including localized groups without a path, in sorted order' do
      shared = @project.new_file('Shared.png')
      localized = @project.main_group.new_variant_group('Localizable.strings')
      @target1.add_resources([shared, @project.main_group.new_variant_group('Main.storyboard')])
      @target2.add_resources([@project.new_file('Shared.png'), @project.new_file('Splash.png'), localized])

      @differ.new_resource_build_files.should == @target2.resources_build_phase.files.last(2).reverse
    end

    it 'distinguishes resources with the same filename in different directories' do
      first = @project.new_group('First', 'First').new_file('Icon.png')
      second = @project.new_group('Second', 'Second').new_file('Icon.png')
      @target1.add_resources([first])
      @target2.add_resources([second])

      @differ.new_resource_build_files.map(&:file_ref).should == [second]
    end

    it 'does not create a resources phase when comparing targets without one' do
      phases = @target1.build_phases.to_a.dup
      @target2.add_resources([@project.new_file('Only.png')])
      @differ.new_resource_build_files.should == @target2.resources_build_phase.files.to_a
      @target1.build_phases.to_a.should == phases
    end
  end
end
