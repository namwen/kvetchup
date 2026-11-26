# Kvetchup loader. `bin/kv install-plugin` copies this into SketchUp's Plugins
# folder with the repo path filled in. It only points SketchUp at the repo;
# everything else lives there, so you never need to reinstall after edits.

kvetchup_plugin = File.join("__KVETCHUP_ROOT__", "lib", "sketchup", "plugin.rb")
if File.exist?(kvetchup_plugin)
  begin
    load kvetchup_plugin
  rescue StandardError, ScriptError => e
    puts "Kvetchup failed to load: #{e.class}: #{e.message}"
  end
else
  puts "Kvetchup: no repo at #{kvetchup_plugin}. Run bin/kv install-plugin from the repo again."
end
