#!/usr/bin/env ruby
# Extrae endpoints de los controllers con su proteccion declarada.
# Uso: ruby endpoints.rb <repo>  -> JSON
require 'json'
repo = ARGV[0] || '/Users/gabrielantonietti/Documents/personal/agustina-bermejo-app'
root = File.join(repo, 'backend/src/main/java/com/red_escuela/backend')
MAP = { 'GetMapping' => 'GET', 'PostMapping' => 'POST', 'PutMapping' => 'PUT', 'PatchMapping' => 'PATCH', 'DeleteMapping' => 'DELETE' }
def first_path(args)
  return '' if args.nil? || (args =~ /\A\s*\w+\s*=/ && args !~ /(?:value|path)\s*=/)
  m = args.match(/(?:value|path)\s*=\s*\{?\s*"([^"]*)"/) || args.match(/\A\s*\{?\s*"([^"]*)"/)
  m ? m[1] : (args.strip.empty? || args !~ /["A-Za-z]/ ? '' : '?')
end
def security_in(text, consts = {})
  out = []
  text.scan(/@(RequiresPermissionWithoutInheritance|RequiresPermission)\(\s*code\s*=\s*(?:"([^"]+)"|([A-Z_]+))\s*,\s*legacyRoles\s*=\s*(?:"([^"]*)"|([A-Z_]+))/m) do |k, c, cconst, r, const|
    c = consts[cconst] || "?#{cconst}" if c.nil?
    r = consts[const] if r.nil?
    out << { 'kind' => k == 'RequiresPermission' ? 'perm' : 'perm_noinherit', 'code' => c, 'legacy' => r }
  end
  text.scan(/@PreAuthorize\(\s*"((?:[^"\\]|\\.)*)"\s*\)/m) do |e|
    out << { 'kind' => 'preauth', 'expr' => e[0] } unless e[0].include?('permissionGate')
  end
  out
end
res = []
Dir.glob(File.join(root, '**/*Controller.java')).sort.each do |f|
  t = File.read(f, encoding: 'UTF-8')
  cls_pos = t.index(/^(?:public\s+)?(?:final\s+)?class\s+\w+/) or next
  head = t[0...cls_pos]
  head_ann = head[(head.rindex(/^import .*;\s*$/) || 0)..-1]
  base = ''
  if (m = head_ann.match(/@RequestMapping\((.*?)\)\s*$/m)) then base = first_path(m[1]) end
  consts = Hash[t.scan(/String\s+([A-Z_]+)\s*=\s*"([^"]*)"/)]
  class_sec = security_in(head_ann, consts)
  body = t[cls_pos..-1]
  prev_end = 0
  body.to_enum(:scan, /@(Get|Post|Put|Patch|Delete)Mapping(?:\(((?:[^()]|\([^()]*\))*)\))?/).map { Regexp.last_match }.each do |mm|
    sig_end = body.index(/\)\s*(?:throws [^{]+)?\{\n/, mm.end(0)) || mm.end(0)
    start = body.rindex(/\n    \}\n/, mm.begin(0)) || 0
    window = body[start...sig_end]
    sig = body[mm.end(0)...sig_end]
    name = sig[/\s(\w+)\(/, 1]
    line = t[0...(cls_pos + mm.begin(0))].count("\n") + 1
    verb = MAP[mm[1] + 'Mapping']
    path = (base + first_path(mm[2])).gsub(%r{//+}, '/')
    path = '/' if path.empty?
    res << { 'controller' => f.sub(root + '/', ''), 'line' => line, 'method' => verb, 'path' => path, 'handler' => name,
             'sec' => security_in(window, consts), 'class_sec' => class_sec }
  end
end
puts JSON.pretty_generate(res)
