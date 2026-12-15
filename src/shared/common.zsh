
srv=()
[[ "${host:-local}" != local ]] && srv=(-S "$host")
cache_dir="${alfred_workflow_cache:-${TMPDIR:-/tmp}/rexfred}"
cache_file="$cache_dir/sessions-${host:-local}.json"
