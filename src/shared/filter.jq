
  ($q | ascii_downcase | split(" ") | map(select(. != ""))) as $terms
  | .items |= (if ($terms | length) == 0 then . else map(select(.valid == false or
      (((.match // .title) | ascii_downcase) as $m | all($terms[]; . as $t | $m | contains($t))))) end)
