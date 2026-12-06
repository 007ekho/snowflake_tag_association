locals {
  # "\"TAG_DB\".\"TAGS\""
  tag_prefix = "\"${upper(var.tag_database)}\".\"${upper(var.tag_schema)}\""

  # Every assignment, fully prepared for the resource.
  assignments = {
    for key, a in var.assignments : key => {
      # "PII_TYPE" -> "\"TAG_DB\".\"TAGS\".\"PII_TYPE\""
      tag_id = "${local.tag_prefix}.\"${upper(a.tag)}\""

      value       = a.value
      object_type = upper(a.object_type)

      # "app_db.public.customers.email" -> "\"APP_DB\".\"PUBLIC\".\"CUSTOMERS\".\"EMAIL\""
      # Existing quotes are stripped first, so quoted input is harmless.
      object_identifiers = [
        for id in a.object_identifiers :
        join(".", [for part in split(".", replace(id, "\"", "")) : "\"${upper(part)}\""])
      ]
    }
  }
}