require 'xcodeproj'
project_path = 'ios/Runner.xcodeproj'
project = Xcodeproj::Project.open(project_path)
target = project.targets.first

# Add swift files
files = [
  'ios/Runner/H264Encoder.swift',
  'ios/Runner/CameraCapture.swift',
  'ios/Runner/RtspServer.swift',
  'ios/Runner/NativeBridgePlugin.swift'
]

runner_group = project.main_group.find_subpath('Runner', false)

files.each do |file_path|
  file_name = File.basename(file_path)
  
  # Check if file already in project
  unless runner_group.files.any? { |f| f.path == file_name }
    file_ref = runner_group.new_file(file_name)
    target.source_build_phase.add_file_reference(file_ref)
    puts "Added #{file_name} to Xcode project"
  else
    puts "#{file_name} already in Xcode project"
  end
end

project.save
