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

      # { database = "prod_core_db", schema = "crm", table = "customers", column = "phone" }
      #   -> "\"PROD_CORE_DB\".\"CRM\".\"CUSTOMERS\".\"PHONE\""
      # compact() drops the parts left out (null), so a SCHEMA becomes "\"PROD_CORE_DB\".\"CRM\"".
      object_identifiers = [
        for o in a.objects :
        join(".", [for part in compact([o.database, o.schema, o.table, o.column]) : "\"${upper(part)}\""])
      ]
    }
  }
}
