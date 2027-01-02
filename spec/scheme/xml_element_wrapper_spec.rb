require File.expand_path('../../spec_helper', __FILE__)

module Xcodeproj
  describe XCScheme::XMLElementWrapper do
    before do
      @wrapper = Xcodeproj::XCScheme::XMLElementWrapper.new
    end

    describe '#create_xml_element_with_fallback' do
      it 'uses node when tag match' do
        node = REXML::Element.new('Expected')
        @wrapper.send(:create_xml_element_with_fallback, node, 'Expected') do
          raise 'Block should not be executed'
        end
        @wrapper.xml_element.should == node
      end

      it 'raise when tag mismatch' do
        node = REXML::Element.new('BadTagName')
        should.raise Xcodeproj::Informative do
          @wrapper.send(:create_xml_element_with_fallback, node, 'Expected')
        end.message.should.match /Wrong XML tag name/
        @wrapper.xml_element.should.nil?
      end

      it 'create a new node when target is not a node itself' do
        block_executed = false
        @wrapper.send(:create_xml_element_with_fallback, 'NotANode', 'Expected') do
          block_executed = true
        end
        @wrapper.xml_element.class.should == REXML::Element
        @wrapper.xml_element.name.should == 'Expected'
        block_executed.should == true
      end

      it 'accept nil input and no block' do
        @wrapper.send(:create_xml_element_with_fallback, nil, 'Expected')
        @wrapper.xml_element.class.should == REXML::Element
        @wrapper.xml_element.name.should == 'Expected'
      end
    end

    describe 'adding an element that is already used' do
      before do
        target = Xcodeproj::Project.new('/foo/bar/baz.xcodeproj').new_target(:application, 'App', :ios)
        @scheme = Xcodeproj::XCScheme.new
        @scheme.add_build_target(target)
        @scheme.set_launch_target(target)
        variables = XCScheme::EnvironmentVariables.new([{ :key => 'A', :value => '1' }])
        @scheme.launch_action.environment_variables = variables
        @entry = @scheme.build_action.entries.first
      end

      it 'keeps it in the same scheme' do
        before = @scheme.build_action.to_s
        expansion = XCScheme::MacroExpansion.new
        expansion.buildable_reference = @entry.buildable_references.first
        @scheme.test_action.add_macro_expansion(expansion)
        @scheme.build_action.to_s.should == before
        @scheme.test_action.macro_expansions.first.buildable_reference.target_name.should == 'App'
      end

      it 'keeps the actions of another scheme, and changes only the copies' do
        before = @scheme.to_s
        other = XCScheme.new
        other.build_action = @scheme.build_action
        other.launch_action = @scheme.launch_action
        other.build_action.to_s.should == @scheme.build_action.to_s
        other.launch_action.to_s.should == @scheme.launch_action.to_s
        @scheme.to_s.should == before

        other.launch_action.build_configuration = 'Other'
        @scheme.to_s.should == before
        @scheme.launch_action.build_configuration = 'Mine'
        other.launch_action.build_configuration.should == 'Other'
        other.to_s.should.include('buildConfiguration = "Other"')
      end

      it 'keeps the environment variables of another action' do
        before = @scheme.launch_action.to_s
        variables = XCScheme::EnvironmentVariables.new
        variables.assign_variable(@scheme.launch_action.environment_variables['A'])
        variables['A'].value = '2'
        variables.xml_element.elements['EnvironmentVariable'].attributes['value'].should == '2'
        @scheme.launch_action.to_s.should == before
      end

      it "doesn't copy the entries of a list that is set again" do
        @scheme.build_action.entries = [@entry]
        @entry.build_for_testing = false
        @scheme.build_action.entries.map(&:build_for_testing?).should == [false]
      end
    end

    describe '#bool_to_string' do
      it 'returns YES when true' do
        @wrapper.send(:bool_to_string, true).should == 'YES'
      end

      it 'returns NO when false' do
        @wrapper.send(:bool_to_string, false).should == 'NO'
      end
    end

    describe '#string_to_bool' do
      it 'returns true when YES' do
        @wrapper.send(:string_to_bool, 'YES').should == true
      end

      it 'returns false when NO' do
        @wrapper.send(:string_to_bool, 'NO').should == false
      end

      it 'raises when unknown string' do
        should.raise Xcodeproj::Informative do
          @wrapper.send(:string_to_bool, 'Meh')
        end.message.should.match /Invalid tag value. Expected YES or NO./
      end
    end
  end
end
