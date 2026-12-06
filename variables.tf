# ---------------------------------------------------------------------------
# Where the tags live (in THIS account)
# ---------------------------------------------------------------------------
variable "tag_database" {
  description = "Database that holds the tags in this account. In the data account, the replicated secondary database."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", var.tag_database))
    error_message = "tag_database must be a plain Snowflake identifier (letters, digits, _ and $; no |, . or \")."
  }
}

variable "tag_schema" {
  description = "Schema that holds the tags."
  type        = string
  default     = "TAGS"

  validation {
    condition     = can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", var.tag_schema))
    error_message = "tag_schema must be a plain Snowflake identifier (letters, digits, _ and $; no |, . or \")."
  }
}

# ---------------------------------------------------------------------------
# Assignments
# ---------------------------------------------------------------------------
variable "assignments" {
  description = <<-EOT
    Stable key => one tag value applied to one or more objects of one type.
      tag         - tag name, e.g. "PII_TYPE"
      value       - tag value, e.g. "EMAIL"
      object_type - DATABASE | SCHEMA | TABLE | VIEW | MATERIALIZED VIEW | DYNAMIC TABLE | COLUMN
      objects     - list of { database, schema, table, column }; fill only the
                    parts the type needs:
                      DATABASE -> database
                      SCHEMA   -> database, schema
                      TABLE    -> database, schema, table   (VIEW etc.: put the view name in table)
                      COLUMN   -> database, schema, table, column
    Keep keys stable: renaming a key removes and re-adds the tag.
  EOT
  type = map(object({
    tag         = string
    value       = string
    object_type = string
    objects = list(object({
      database = string
      schema   = optional(string)
      table    = optional(string)
      column   = optional(string)
    }))
  }))
  default = {}

  # --- Tag and value -------------------------------------------------------
  validation {
    condition     = alltrue([for a in values(var.assignments) : can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", a.tag))])
    error_message = "tag must be a plain tag name (e.g. PII_TYPE); database and schema are added for you."
  }

  validation {
    condition     = alltrue([for a in values(var.assignments) : length(trimspace(a.value)) > 0])
    error_message = "value must not be empty."
  }

  # --- Object type ---------------------------------------------------------
  validation {
    condition = alltrue([
      for a in values(var.assignments) : contains(
        ["DATABASE", "SCHEMA", "TABLE", "VIEW", "MATERIALIZED VIEW", "DYNAMIC TABLE", "COLUMN"],
        upper(a.object_type)
      )
    ])
    error_message = "object_type must be one of DATABASE, SCHEMA, TABLE, VIEW, MATERIALIZED VIEW, DYNAMIC TABLE, COLUMN."
  }

  # --- Objects -------------------------------------------------------------
  validation {
    condition     = alltrue([for a in values(var.assignments) : length(a.objects) > 0])
    error_message = "Each assignment needs at least one object."
  }

  validation {
    condition = alltrue(flatten([
      for a in values(var.assignments) : [
        for o in a.objects : alltrue([
          for part in compact([o.database, o.schema, o.table, o.column]) :
          can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", part))
        ])
      ]
    ]))
    error_message = "database, schema, table and column must be plain identifiers (no dots or quotes)."
  }

  # Each type needs exactly the right parts: no missing ones, no extras.
  validation {
    condition = alltrue(flatten([
      for a in values(var.assignments) : [
        for o in a.objects :
        [o.schema != null, o.table != null, o.column != null] == lookup({
          DATABASE            = [false, false, false]
          SCHEMA              = [true, false, false]
          TABLE               = [true, true, false]
          VIEW                = [true, true, false]
          "MATERIALIZED VIEW" = [true, true, false]
          "DYNAMIC TABLE"     = [true, true, false]
          COLUMN              = [true, true, true]
        }, upper(a.object_type), [])
      ]
    ]))
    error_message = "Wrong parts for the object_type. DATABASE: database. SCHEMA: database + schema. TABLE/VIEW: database + schema + table. COLUMN: database + schema + table + column."
  }

  validation {
    condition = alltrue([
      for a in values(var.assignments) :
      length(a.objects) == length(distinct([
        for o in a.objects : upper(join(".", compact([o.database, o.schema, o.table, o.column])))
      ]))
    ])
    error_message = "The same object is listed twice in one assignment."
  }

  # --- Uniqueness ----------------------------------------------------------
  validation {
    condition = length(var.assignments) == length(distinct([
      for a in values(var.assignments) : "${upper(a.tag)}|${a.value}|${upper(a.object_type)}"
    ]))
    error_message = "Two assignments share the same tag + value + object_type. Merge their objects into one entry."
  }

  validation {
    condition = length(flatten([
      for a in values(var.assignments) : [
        for o in a.objects : upper("${a.tag}|${a.object_type}|${join(".", compact([o.database, o.schema, o.table, o.column]))}")
      ]
    ])) == length(distinct(flatten([
      for a in values(var.assignments) : [
        for o in a.objects : upper("${a.tag}|${a.object_type}|${join(".", compact([o.database, o.schema, o.table, o.column]))}")
      ]
    ])))
    error_message = "An object is given two values for the same tag. An object can hold only one value per tag."
  }
}
