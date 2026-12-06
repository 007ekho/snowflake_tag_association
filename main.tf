resource "snowflake_tag_association" "this" {
  for_each = local.assignments

  tag_id             = each.value.tag_id
  tag_value          = each.value.value
  object_type        = each.value.object_type
  object_identifiers = each.value.object_identifiers
}