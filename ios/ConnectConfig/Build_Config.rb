#!/usr/bin/env ruby
require 'json'

#--------------------------------------------------------------------------------------------
# Copyright (C) 2026 Acoustic, L.P. All rights reserved.
#
# NOTICE: This file contains material that is confidential and proprietary to
# Acoustic, L.P. and/or other developers. No license is granted under any intellectual or
# industrial property rights of Acoustic, L.P. except as may be provided in an agreement with
# Acoustic, L.P. Any unauthorized copying or distribution of content from this file is
# prohibited.
#--------------------------------------------------------------------------------------------

# Writes the app's ConnectConfig.json into the AcousticConnectConfig.bundle that the
# bundle target has already built, before the bundle is copied into the framework or the
# app. It never writes into the plugin's own directory, which is read-only in the pub
# cache. A missing bundle means that order broke, so the write fails the build.

pods_root   = ARGV[0]
config_file = ARGV[1]
output_path = ARGV[2]

puts "*********Build_Config.rb*********"
puts "Pods root:#{pods_root}"
puts "Config file:#{config_file}"
puts "Output:#{output_path}"
puts "**********************************"

# The app root is the Podfile's parent directory, as in the React Native wrapper.
config_path = "#{pods_root}/../../#{config_file}"
config_path = "#{pods_root}/../#{config_file}" unless File.exist?(config_path)

unless File.exist?(config_path)
    puts "ConnectConfig.json does not exist at:#{config_path}, keeping the plugin defaults"
    exit
end

puts "Read from ConnectConfig.json at:#{config_path}"
config = JSON.pretty_generate(JSON.parse(File.read(config_path)))

if File.exist?(output_path) && File.read(output_path) == config
    puts "#{output_path} is up to date"
else
    File.write(output_path, config)
    puts "Wrote #{output_path}"
end
