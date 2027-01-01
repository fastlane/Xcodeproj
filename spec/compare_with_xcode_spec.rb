require File.expand_path('../spec_helper', __FILE__)
require 'open3'
require 'rbconfig'

describe 'script/compare_with_xcode' do
  extend SpecHelper::TemporaryDirectory

  before do
    FileUtils.cp_r(fixture_path('Sample Project/Cocoa Application.xcodeproj'), temporary_directory)
    @project = temporary_directory + 'Cocoa Application.xcodeproj'
  end

  # Runs the script with an `xcodebuild` that only runs the given shell command in the copied project.
  def compare(save)
    bin = temporary_directory + 'bin'
    bin.mkpath
    (bin + 'xcodebuild').write(<<-SH.gsub(/^ {6}/, ''))
      #!/bin/sh
      [ "$1" = -version ] && echo 'Xcode 0.0' && exit
      for project; do :; done
      cd "$project" && #{save}
    SH
    (bin + 'xcodebuild').chmod(0o755)
    script = File.expand_path('../../script/compare_with_xcode', __FILE__)
    Open3.capture2e({ 'PATH' => "#{bin}:#{ENV['PATH']}" }, RbConfig.ruby, script, @project.to_s)
  end

  it 'succeeds when Xcodeproj keeps the file saved by Xcode as it is' do
    output, status = compare('true')
    status.exitstatus.should == 0
    output.scan('Nothing.').size.should == 2
  end

  it 'shows what Xcodeproj changes, and leaves the original project alone' do
    before = (@project + 'project.pbxproj').read
    output, status = compare('echo "// saved by Xcode" >> project.pbxproj')
    status.exitstatus.should == 1
    output.should.include "\n+// saved by Xcode"
    output.should.include "\n-// saved by Xcode"
    (@project + 'project.pbxproj').read.should == before
  end

  it 'fails when Xcode cannot save the project' do
    output, status = compare('{ echo "not a project"; exit 65; }')
    status.exitstatus.should == 2
    output.should.include 'not a project'
  end
end
