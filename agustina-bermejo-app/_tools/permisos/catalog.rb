#!/usr/bin/env ruby
# Reconstruye el catalogo de permisos aplicando en orden las migraciones Flyway.
# Uso: ruby catalog.rb <repo>   -> imprime JSON
require 'json'
repo = ARGV[0] || '/Users/gabrielantonietti/Documents/personal/agustina-bermejo-app'
dir = File.join(repo, 'backend/src/main/resources/db/migration')
files = Dir.glob(File.join(dir, 'V*__*.sql')).sort_by { |f| File.basename(f)[/V(\d+)/, 1].to_i }
cat = {}
grants = Hash.new { |h, k| h[k] = [] }
ROW = /\(\s*'([^']+)',\s*'([^']+)',\s*'((?:[^']|'')*)',\s*(true|false)(?:,\s*(true|false))?\s*\)/
files.each do |f|
  text = File.read(f, encoding: 'UTF-8')
  text.split(/;\s*\n/).each do |st|
    s = st.strip
    if s =~ /\Ainsert into permission \(/i
      s.scan(ROW) do |code, mod, desc, fixed, sens|
        cat[code] = { 'module' => mod, 'description' => desc.gsub("''", "'"), 'fixed' => fixed == 'true', 'sensitive' => sens == 'true', 'since' => File.basename(f)[/V\d+/] }
      end
    elsif s =~ /\Ainsert into role_permission/i
      pairs = s.scan(/\(\s*'([A-Z_]+)',\s*'([a-z_.\-]+)'\s*\)/)
      if pairs.empty? && s =~ /select\s+'([A-Z_]+)'/i
        role = $1
        codes = s[/where.*/im].to_s.scan(/'([a-z_.\-]+)'/).flatten
        pairs = codes.map { |c| [role, c] }
      end
      pairs.each { |r, c| grants[c] << r unless grants[c].include?(r) }
    elsif s =~ /\Aupdate permission set sensitive = true where (.*)/im
      $1.scan(/'([a-z_.\-]+)'/).flatten.each { |c| cat[c]['sensitive'] = true if cat[c] }
    elsif s =~ /\Aupdate permission set fixed_to_director = true\s+where (.*)/im
      $1.scan(/'([a-z_.\-]+)'/).flatten.each { |c| cat[c]['fixed'] = true if cat[c] }
    elsif s =~ /\Adelete from role_permission/i && s.include?("fixed_to_director and code like 'billing.%'")
      cat.each { |c, v| grants[c] = grants[c] & ['DIRECTOR'] if v['fixed'] && c.start_with?('billing.') }
    end
  end
end
cat.each { |c, v| v['roles'] = grants[c].sort }
puts JSON.pretty_generate(cat)
