#!/usr/bin/env ruby
# encoding: utf-8# Genera la nota del catalogo de permisos (P1108).
# Uso: ruby report.rb <repo> <salida.md>   (requiere catalog.rb y endpoints.rb en la misma carpeta)
require 'json'
require 'open3'
repo = ARGV[0] || '/Users/gabrielantonietti/Documents/personal/agustina-bermejo-app'
out_path = ARGV[1] || 'permisos.md'
here = File.dirname(File.expand_path(__FILE__))
cat = JSON.parse(`ruby #{here}/catalog.rb #{repo}`)
eps = JSON.parse(`ruby #{here}/endpoints.rb #{repo}`)
sha = `git -C #{repo} rev-parse --short HEAD`.strip
src = File.join(repo, 'backend/src/main/java/com/red_escuela/backend')

ROLES = %w[DIRECTOR SUBDIRECTOR ADMINISTRATIVO PRECEPTOR DOCENTE ALUMNO]
CATEGORIES = [
  ['Avisos', 'Avisos a comisiones, audiencias y confirmaciones de lectura.'],
  ['Facturación', 'Cobros, comprobantes, precios, descuentos, planes de pago, corridas de facturación y medios de pago.'],
  ['Inscripciones', 'Postulaciones, inscripciones, cambios de comisión, listas de espera, equivalencias, aspirantes y charlas informativas.'],
  ['Asistencia', 'Registro, justificación y corrección de asistencia.'],
  ['Evaluación', 'Notas, esquemas, mesas de examen, actas y cierres de comisión.'],
  ['Estructura académica', 'Carreras, planes, materias, cursos, comisiones, ciclos, períodos, aulas, feriados y asignación de personal.'],
  ['Egreso', 'Solicitudes de egreso y su revisión.'],
  ['Documentos y constancias', 'Constancias y certificados: emisión, aprobación, plantillas, firmantes, excepciones y verificación. (Propuesta: no está en la base de nueve.)'],
  ['Personas y accesos', 'Alumnos, personal, cuentas, autenticación, documentos legales, grilla de permisos y asignación de preceptores.'],
  ['Notificaciones', 'Difusiones, plantillas, audiencias, entrega, reportes y oleadas de invitación.'],
  ['Configuración institucional', 'Ajustes del instituto, medios de pago habilitados, WhatsApp, módulos y operación de la plataforma. (Propuesta.)'],
  ['Auditoría e importación', 'Registro de auditoría e importación masiva de datos. (Propuesta.)'],
  ['Sin categoría clara', 'Lo que no entra con certeza en ninguna de las anteriores.']
].freeze
MODULE_CATEGORY = {
  'announcement' => 'Avisos', 'billing' => 'Facturación', 'enrollment' => 'Inscripciones', 'informative_session' => 'Inscripciones',
  'attendance' => 'Asistencia', 'evaluation' => 'Evaluación', 'academicstructure' => 'Estructura académica', 'graduation' => 'Egreso',
  'certificate' => 'Documentos y constancias', 'document' => 'Documentos y constancias', 'identity' => 'Personas y accesos',
  'notification' => 'Notificaciones', 'platform' => 'Configuración institucional', 'audit' => 'Auditoría e importación', 'dataimport' => 'Auditoría e importación'
}.freeze
PREFIX_CATEGORY = [
  [%r{\Aacademicrecord/}, 'Estructura académica'], [%r{\Aacademicstructure/}, 'Estructura académica'],
  [%r{\Aannouncement/}, 'Avisos'], [%r{\Abilling/}, 'Facturación'], [%r{\Aattendance/}, 'Asistencia'],
  [%r{\Aevaluation/}, 'Evaluación'], [%r{\Aenrollment/}, 'Inscripciones'], [%r{\Adataimport/}, 'Auditoría e importación'],
  [%r{\Agraduation/controller/}, 'Egreso'], [%r{\Agraduation/}, 'Documentos y constancias'],
  [%r{\Aidentity/controller/AuditLog}, 'Auditoría e importación'], [%r{\Aidentity/}, 'Personas y accesos'],
  [%r{\Anotification/}, 'Notificaciones'], [%r{\Aplatform/}, 'Configuración institucional'], [%r{\Ashared/}, 'Sin categoría clara']
].freeze
def category_of(ep)
  code = ep['sec'].map { |s| s['code'] }.compact.first
  return MODULE_CATEGORY[code.split('.').first] if code
  PREFIX_CATEGORY.find { |re, _| ep['controller'] =~ re }&.last || 'Sin categoría clara'
end
def norm(path)
  path.gsub(/\{[^}]+\}/, '{}')
end

# --- SecurityConfig
sc = File.read(File.join(src, 'config/SecurityConfig.java'), encoding: 'UTF-8')
rules = sc.scan(/\.requestMatchers\((?:HttpMethod\.(\w+),\s*)?"([^"]+)"\)\.(permitAll\(\)|hasRole\(\w+\)|authenticated\(\))/).map do |verb, pat, kind|
  re = Regexp.new('\A' + Regexp.escape(pat).gsub('\*\*', '.*').gsub('\*', '[^/]*') + '\z')
  [verb, re, pat, kind.sub(/\(.*\)/, '').sub('hasRole', 'PLATFORM_ADMIN')]
end
# --- CSV
csv_path = Dir.glob(File.join(repo, 'backend/src/test/**/*authorization*matrix*.csv')).first
csv = {}
hdr = nil
File.readlines(csv_path, encoding: 'UTF-8').each do |l|
  cols = l.chomp.split(',', -1)
  if hdr.nil? then hdr = cols; next end
  row = Hash[hdr.zip(cols)]
  csv["#{row['method']} #{norm(row['path'])}"] = row
end
# --- clasificacion de endpoints
eps.each do |e|
  e['cat'] = category_of(e)
  key = "#{e['method']} #{norm(e['path'])}"
  e['csv'] = csv[key]
  e['own'] = e['csv'] ? e['csv']['ownership'].to_s : nil
  perm = e['sec'].find { |s| s['code'] }
  expr = (e['sec'].find { |s| s['expr'] } || e['class_sec'].find { |s| s['expr'] })&.fetch('expr')
  if perm
    e['kind'] = :perm; e['rule'] = "`#{perm['code']}`" + (perm['kind'] == 'perm_noinherit' ? ' (sin herencia)' : '')
    e['legacy'] = perm['legacy'].split(',').map { |r| r.strip.sub('ROLE_', '') }
    e['code'] = perm['code']
  elsif expr
    if expr =~ /\AisAuthenticated\(\)\z/ then e['kind'] = :auth; e['rule'] = 'autenticado'
    else e['kind'] = :role; e['rule'] = "rol: `#{expr}`" end
  else
    r = rules.find { |v, re, _, _| (v.nil? || v == e['method']) && e['path'] =~ re }
    if r
      e['kind'] = r[3] == 'permitAll' ? :public : (r[3] == 'authenticated' ? :auth : :platform)
      e['rule'] = { 'permitAll' => 'pública', 'authenticated' => 'autenticado', 'PLATFORM_ADMIN' => 'rol: `PLATFORM_ADMIN` (SecurityConfig)' }[r[3]]
    elsif e['path'].start_with?('/me/') || e['path'] == '/me'
      e['kind'] = :auth; e['rule'] = 'autenticado (autoservicio /me, SecurityConfig)'
    else
      e['kind'] = :gap; e['rule'] = '**sin protección explícita** (solo autenticado)'
    end
  end
end

# --- tabla ENFORCE/legacy vs semilla
def expand(roles)
  roles.include?('ADMINISTRATIVO') ? (roles | ['SUBDIRECTOR']) : roles
end
legacy_by_code = Hash.new { |h, k| h[k] = [] }
noinh = {}
eps.each { |e| next unless e['code']; legacy_by_code[e['code']] |= e['legacy']; noinh[e['code']] = true if e['rule'].include?('sin herencia') }
used = legacy_by_code.keys
# --- usos programaticos de codigos
all_java = Dir.glob(File.join(src, '**/*.java')).reject { |f| f.include?('/shared/permission/') }
java_text = all_java.map { |f| [f, File.read(f, encoding: 'UTF-8')] }.to_h
prog_used = {}
cat.each_key do |c|
  next if used.include?(c)
  hit = java_text.find { |f, t| t.include?("\"#{c}\"") }
  prog_used[c] = hit.first.sub(src + '/', '') if hit
end
unused = cat.keys - used - prog_used.keys
missing = used - cat.keys

# --- chequeos por rol
role_hits = []
pat = /hasRole|hasAnyRole|ROLE_[A-Z_]+|isTeacherOnly|isUserInRole|getAuthorities|hasAuthority|AuthorizationRole\./
all_java.each do |f|
  rel = f.sub(src + '/', '')
  java_text[f].each_line.with_index(1) do |line, i|
    next unless line =~ pat
    next if line =~ /@RequiresPermission(WithoutInheritance)?\(/ || line =~ /^\s*legacyRoles\s*=/ || line =~ /^\s*import /
    infra = rel =~ %r{\A(config/|shared/audit/)}
    tag = if infra then 'infra (no migra)'
          elsif line =~ /@PreAuthorize/ then 'PreAuthorize por rol'
          elsif line =~ /LEGACY|legacy/ then 'constante legacyRoles'
          else 'chequeo programático' end
    role_hits << [tag, rel, i, line.strip]
  end
end
# modulos dependientes del nombre legacy en annotation
perm_annotations = eps.count { |e| e['kind'] == :perm }

# --- CSV vs codigo
csv_only = csv.keys - eps.map { |e| "#{e['method']} #{norm(e['path'])}" }.uniq
code_only = eps.reject { |e| e['csv'] }
dups = eps.group_by { |e| "#{e['method']} #{norm(e['path'])}" }.select { |_, a| a.size > 1 }
mismatch = []
eps.each do |e|
  next unless e['csv'] && %i[perm role].include?(e['kind'])
  allowed = %w[ALUMNO DOCENTE PRECEPTOR ADMINISTRATIVO SUBDIRECTOR DIRECTOR].select { |r| e['csv'][r] == 'ALLOW' }
  expected = if e['kind'] == :perm
               base = e['legacy']; base = expand(base) unless e['rule'].include?('sin herencia'); base
             else
               expand((e['sec'].find { |s| s['expr'] } || e['class_sec'].find { |s| s['expr'] })['expr'].scan(/'([A-Z_]+)'/).flatten)
             end
  next if e['kind'] == :role && e['rule'] =~ /#request|\band\b/
  next if (allowed.sort == expected.sort) || (e['kind'] == :perm && allowed.sort == (expected | ['DIRECTOR']).sort)
  mismatch << [e, allowed, expected, (allowed - expected - ['DIRECTOR']), (expected - allowed)]
end

# --- render
def cell(s)
  s.to_s.gsub('|', '\|')
end
o = []
o << "---\nproyecto: agustina-bermejo-app\ntipo: spec\nepica: P1108\nfecha: 2026-11-28\nrelacionado: \"[[P1108 - Cierre: grilla como única fuente (28-nov)]]\"\n---\n"
o << "# P1108 - Catálogo de permisos y relevamiento de endpoints\n"
o << "Relevamiento generado desde `origin/develop` (commit `#{sha}`) el 28-nov-2026. Solo lectura del repo; se regenera con los scripts de `_tools/permisos/` (ver al pie).\n"
by_mod = cat.group_by { |_, v| v['module'] }
o << "## Resumen\n"
o << "- **#{cat.size} códigos** en #{by_mod.size} módulos; **#{cat.count { |_, v| v['sensitive'] }} sensibles** y **#{cat.count { |_, v| v['fixed'] }} fijos al Director**."
o << "- **#{eps.size} endpoints** en #{eps.map { |e| e['controller'] }.uniq.size} controllers; la matriz CSV tiene #{csv.size} filas."
kinds = eps.group_by { |e| e['kind'] }.transform_values(&:size)
o << "- Protección declarada: #{kinds[:perm].to_i} por permiso (`@RequiresPermission`, todavía con `legacyRoles` y modo LEGACY por defecto), **#{kinds[:role].to_i} por rol (`@PreAuthorize`/SecurityConfig)**, #{kinds[:auth].to_i} solo autenticado, #{kinds[:public].to_i} públicos, #{kinds[:platform].to_i} `PLATFORM_ADMIN`, **#{kinds[:gap].to_i} sin protección explícita**."
o << "- Chequeos por nombre de rol pendientes fuera de la infraestructura de permisos: **#{role_hits.count { |h| !h[0].start_with?('infra') }}** líneas (#{role_hits.reject { |h| h[0].start_with?('infra') }.group_by(&:first).map { |k, v| "#{k}: #{v.size}" }.join(', ')})."
o << "- Códigos que ningún endpoint usa: #{unused.size} (más #{prog_used.size} usados solo de forma programática); códigos usados por endpoints y ausentes del catálogo: #{missing.size}."
o << "- El Director tiene todos los códigos implícitamente (`PermissionSnapshot.grants`); SUBDIRECTOR hereda ADMINISTRATIVO (`RoleInheritance`) salvo en `@RequiresPermissionWithoutInheritance`. ALUMNO no figura en la grilla.\n"
o << "### Códigos por módulo y categoría\n"
o << "| Módulo | Categoría | Códigos | Sensibles | Fijos |\n|---|---|---|---|---|"
by_mod.each { |m, a| o << "| `#{m}` | #{MODULE_CATEGORY[m]} | #{a.size} | #{a.count { |_, v| v['sensitive'] }} | #{a.count { |_, v| v['fixed'] }} |" }
o << ""
o << "## Decisiones sobre categorías\n"
o << "La pantalla de la grilla (`frontend/src/features/permissions/lib/permissionGrid.js`, `MODULE_LABELS`) ya agrupa por módulo con 13 etiquetas; el backend no tiene un campo categoría (la tabla `permission` solo tiene `module`). Las nueve categorías de Gabriel coinciden con esas etiquetas. Cambios respecto de la base (a aprobar):\n"
o << "- **Agregada «Documentos y constancias»** (módulos `certificate` y `document`, #{cat.count { |_, v| %w[certificate document].include?(v['module']) }} códigos): es el segundo bloque más grande después de Facturación y no es Egreso (la grilla hoy lo llama «Certificados de egreso»)."
o << "- **«Egreso» queda solo con `graduation`** (solicitudes de egreso y su revisión)."
o << "- **Agregada «Configuración institucional»** (`platform`): ajustes del instituto, medios de pago habilitados y WhatsApp."
o << "- **Agregada «Auditoría e importación»** (`audit` y `dataimport`): son transversales, de uso exclusivo de Director o Subdirector."
o << "- **`informative_session` va a «Inscripciones»** (charlas para aspirantes); hoy la grilla la muestra con el nombre crudo del módulo."
o << "- **Endpoints sin permiso heredan la categoría de su paquete**; `academicrecord` (horario, calendario y legajo del alumno) va a «Estructura académica» por no tener mejor lugar.\n"
o << "## Categorías\n"
o << "(Los endpoints sin código de permiso se ubican por paquete; los módulos de código por la tabla de mapeo del final.)\n"
CATEGORIES.each do |name, desc|
  codes = cat.select { |_, v| MODULE_CATEGORY[v['module']] == name }.keys
  n_ep = eps.count { |e| e['cat'] == name }
  o << "### #{name}\n#{desc}\n"
  o << "- Códigos (#{codes.size}): #{codes.empty? ? 'ninguno' : codes.map { |c| "`#{c}`" }.join(', ')}"
  o << "- Endpoints: #{n_ep}\n"
end
o << "### Sin categoría clara\n"
unclear = eps.select { |e| e['cat'] == 'Sin categoría clara' }
o << (unclear.empty? ? 'Nada.' : unclear.map { |e| "- `#{e['method']} #{e['path']}` (#{e['controller']}:#{e['line']}): propuesta, «Configuración institucional» (túnel público de monitoreo hacia Sentry)." }.join("\n"))
o << ""
o << "## Catálogo de permisos por categoría\n"
o << "Semilla: ✓ = fila explícita en `role_permission` tras aplicar todas las migraciones; **D** = el Director siempre lo tiene (implícito); (h) = SUBDIRECTOR lo recibe por herencia de ADMINISTRATIVO. ALUMNO no se siembra. «Fijo» = solo Director, no delegable; «Sens.» = sensible (cambiarlo audita aparte).\n"
CATEGORIES.each do |name, _|
  rows = cat.select { |_, v| MODULE_CATEGORY[v['module']] == name }
  next if rows.empty?
  o << "### #{name}\n"
  o << "| Código | Módulo | Descripción | Sens. | Fijo | Director | Subdirector | Administrativo | Preceptor | Docente | Alumno | Desde |\n|---|---|---|---|---|---|---|---|---|---|---|---|"
  rows.each do |c, v|
    r = v['roles']
    sub = r.include?('SUBDIRECTOR') ? '✓' : (r.include?('ADMINISTRATIVO') ? '(h)' : '·')
    o << "| `#{c}` | #{v['module']} | #{cell(v['description'])} | #{v['sensitive'] ? 'sí' : ''} | #{v['fixed'] ? 'sí' : ''} | D | #{sub} | #{r.include?('ADMINISTRATIVO') ? '✓' : '·'} | #{r.include?('PRECEPTOR') ? '✓' : '·'} | #{r.include?('DOCENTE') ? '✓' : '·'} | #{r.include?('ALUMNO') ? '✓' : '·'} | #{v['since']} |"
  end
  o << ""
end
o << "## Endpoints por categoría\n"
o << "Regla: permiso (`código`), rol (`@PreAuthorize` o SecurityConfig), autenticado o pública. Ownership sale de la columna `ownership` de la matriz CSV (vacío si el CSV no lo declara o la fila no existe). Todos los `@RequiresPermission` siguen con `legacyRoles`; el detalle por rol está en la matriz.\n"
CATEGORIES.each do |name, _|
  rows = eps.select { |e| e['cat'] == name }
  next if rows.empty?
  o << "### #{name} (#{rows.size})\n"
  o << "| Controller | Método | Ruta | Permiso o regla | Ownership |\n|---|---|---|---|---|"
  rows.sort_by { |e| [e['controller'], e['line']] }.each do |e|
    ctrl = File.basename(e['controller'], '.java').sub('Controller', '')
    o << "| #{ctrl} | #{e['method']} | `#{cell(e['path'])}` | #{cell(e['rule'])} | #{e['own'] ? e['own'] : (e['csv'] ? '' : 'n/d')} |"
  end
  o << ""
end
o << "## Mapeo categoría y módulo\n"
o << "| Categoría | Módulos de código | Paquetes de controllers sin código |\n|---|---|---|"
CATEGORIES.each do |name, _|
  mods = MODULE_CATEGORY.select { |_, c| c == name }.keys
  pk = eps.select { |e| e['cat'] == name && e['kind'] != :perm }.map { |e| e['controller'].split('/').first(2).join('/').sub(/\.java\z/, '') }.uniq.sort
  o << "| #{name} | #{mods.map { |m| "`#{m}`" }.join(', ')} | #{pk.first(8).map { |p| "`#{p}`" }.join(', ')}#{pk.size > 8 ? ' …' : ''} |"
end
o << ""
o << "## Chequeos por nombre de rol pendientes\n"
o << "Los que la migración tiene que eliminar o convertir a permiso. Incluyen además las **#{perm_annotations} anotaciones `@RequiresPermission`** que todavía llevan `legacyRoles` (y se borran cuando el módulo pase a ENFORCE). Se excluyen `shared/permission` y, listados aparte, `config/` y `shared/audit` (infraestructura que lee roles sin decidir negocio).\n"
role_hits.group_by(&:first).sort_by { |k, _| k.start_with?('infra') ? 1 : 0 }.each do |tag, hs|
  o << "### #{tag} (#{hs.size})\n"
  hs.each { |_, f, i, l| o << "- `#{f}:#{i}` `#{cell(l[0, 150])}`" }
  o << ""
end
o << "## Huecos\n"
o << "### Endpoints sin protección explícita (#{eps.count { |e| e['kind'] == :gap }})\n"
o << "Caen en `anyRequest().access(authenticatedExceptPlatformAdmin)` de SecurityConfig: cualquier usuario autenticado salvo PLATFORM_ADMIN. No incluye `/me/**` (autoservicio por identidad) ni los públicos.\n"
eps.select { |e| e['kind'] == :gap }.each { |e| o << "- `#{e['method']} #{e['path']}` (`#{e['controller']}:#{e['line']}`)#{e['own'].to_s.empty? ? '' : ", ownership #{e['own']}"}" }
o << ""
o << "### Protegidos por rol y no por permiso (#{eps.count { |e| e['kind'] == :role }})\n"
eps.select { |e| e['kind'] == :role }.sort_by { |e| [e['cat'], e['controller']] }.each { |e| o << "- `#{e['method']} #{e['path']}` #{e['rule']} (`#{e['controller']}:#{e['line']}`)" }
o << ""
o << "### Códigos del catálogo sin endpoint (#{unused.size})\n"
o << (unused.empty? ? 'Ninguno.' : unused.map { |c| "- `#{c}`: #{cat[c]['description']}" }.join("\n"))
o << ""
o << "### Códigos usados solo de forma programática (#{prog_used.size})\n"
prog_used.each { |c, f| o << "- `#{c}` en `#{f}`" }
o << ""
o << "### Códigos usados por endpoints y ausentes del catálogo (#{missing.size})\n"
o << (missing.empty? ? 'Ninguno.' : missing.map { |c| "- `#{c}`" }.join("\n"))
o << ""
dif = used.select { |c| cat[c] }.map do |c|
  leg = legacy_by_code[c] - ['DIRECTOR']
  leg = expand(leg) unless noinh[c]
  seed = cat[c]['roles']
  seed = expand(seed) unless noinh[c]
  seed -= ['DIRECTOR']
  [c, leg.sort, seed.sort] if leg.sort != seed.sort && !cat[c]['fixed']
end.compact
o << "### Semilla distinta de `legacyRoles` (#{dif.size} códigos)\n"
o << "Al pasar a ENFORCE cambia quién entra. Se compara la unión de `legacyRoles` de todos los endpoints del código contra la semilla, sin contar al Director (siempre tiene todo) y con la herencia SUBDIRECTOR→ADMINISTRATIVO; se omiten los fijos al Director.\n"
o << "| Código | legacyRoles | Semilla |\n|---|---|---|"
dif.each { |c, l, s| o << "| `#{c}` | #{l.join(', ')} | #{s.join(', ')} |" }
o << ""
o << "### Matriz CSV contra el código\n"
o << "- Filas del CSV sin endpoint en el código: #{csv_only.size}#{csv_only.empty? ? '' : ' → ' + csv_only.first(30).map { |k| "`#{k}`" }.join(', ')}"
o << "- Endpoints del código sin fila en el CSV: #{code_only.size}#{code_only.empty? ? '' : ' → ' + code_only.first(30).map { |e| "`#{e['method']} #{e['path']}`" }.join(', ')}"
o << "- Rutas duplicadas con la misma firma normalizada: #{dups.size}#{dups.empty? ? '' : ' → ' + dups.keys.first(15).map { |k| "`#{k}`" }.join(', ')}"
extra = mismatch.select { |m| !m[3].empty? }
short = mismatch.select { |m| m[3].empty? }
short_own = short.reject { |m| m[0]['own'].to_s.empty? }
o << "- Comparación de roles ALLOW del CSV contra el `legacyRoles` o `hasRole` de la anotación (con herencia, aceptando DIRECTOR extra): #{mismatch.size} filas difieren."
o << "  - **El CSV permite un rol que la anotación no lista** (#{extra.size}):"
extra.each { |e, a, x, ex, _| o << "    - `#{e['method']} #{e['path']}`: sobra #{ex.join(',')} en el CSV (CSV #{a.join(',')} contra anotación #{x.join(',')}) (`#{e['controller']}:#{e['line']}`)" }
o << "  - **El CSV niega un rol que la anotación lista** (#{short.size}): #{short_own.size} con ownership declarado (la fila prueba un actor sin vínculo, esperable) y #{short.size - short_own.size} sin ownership. Los sin ownership:"
short.select { |m| m[0]['own'].to_s.empty? }.each { |e, a, x, _, fal| o << "    - `#{e['method']} #{e['path']}`: falta #{fal.join(',')} en el CSV (`#{e['controller']}:#{e['line']}`)" }
o << ""
o << "## Cómo regenerarlo\n"
o << "Scripts en Ruby (el de macOS, 2.6) en `agustina-bermejo-vault/agustina-bermejo-app/_tools/permisos/`:\n"
o << "- `catalog.rb <repo>`: aplica en orden las migraciones Flyway (`insert into permission`, `role_permission`, `update ... sensitive/fixed_to_director`, el `delete` de V431) y emite el catálogo en JSON."
o << "- `endpoints.rb <repo>`: extrae de cada `*Controller.java` los `@Get/Post/Put/Patch/DeleteMapping`, el `@RequestMapping` de clase, `@RequiresPermission*` y `@PreAuthorize`, en JSON."
o << "- `report.rb <repo> <salida.md>`: cruza todo con SecurityConfig y la matriz CSV y escribe esta nota. Las categorías están en las constantes `CATEGORIES`, `MODULE_CATEGORY` y `PREFIX_CATEGORY` al inicio.\n"
o << "```\ncd agustina-bermejo-vault/agustina-bermejo-app/_tools/permisos\ngit -C <repo> fetch origin develop && git -C <repo> checkout --detach origin/develop\nruby report.rb <repo> \"../../Roadmap backend/P1108 - Catálogo de permisos (28-nov).md\"\n```\n"
o << "Limitaciones: los paths con constantes se marcan con `?`; el análisis de herencia/semilla ignora `permission_module_mode` (solo V455 siembra un modo ENFORCE) y las migraciones que modifican descripciones; el ownership es el del CSV, no el del código."
File.write(out_path, o.join("\n") + "\n")
puts "ok #{out_path} #{o.join("\n").size} chars"
