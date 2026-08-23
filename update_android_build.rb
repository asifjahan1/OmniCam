file = "android/build.gradle.kts"
content = File.read(file)
if content.include?("mavenCentral()") && !content.include?("jitpack.io")
  content.gsub!("mavenCentral()", "mavenCentral()\n        maven { url = uri(\"https://jitpack.io\") }")
  File.write(file, content)
end
