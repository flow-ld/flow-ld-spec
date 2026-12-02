# builds a flow whose paths are made absolute from the context's base
$ARGS.named.__flow_ld[0].base as $base |
{type: "Cascade", subflows: [
  {type: "Fetch", location: "\($base)/../data/d.json"},
  {type: "Jq", filter_ref: "\($base)/get-x.jq"},
  {type: "Jq", filter_code: ". * 10"}
]}
