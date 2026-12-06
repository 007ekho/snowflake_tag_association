output "association_ids" {
  description = "Assignment key => provider ID (tag|value|object_type)."
  value       = { for k, a in snowflake_tag_association.this : k => a.id }
}

output "tagged_objects" {
  description = "Assignment key => quoted identifiers that carry the tag."
  value       = { for k, a in local.assignments : k => a.object_identifiers }
}