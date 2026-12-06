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
      tag                - tag name, e.g. "PII_TYPE"
      value              - tag value, e.g. "EMAIL"
      object_type        - COLUMN, TABLE, VIEW, SCHEMA, DATABASE, WAREHOUSE, ...
      object_identifiers - unquoted dotted names, e.g. "APP_DB.PUBLIC.CUSTOMERS.EMAIL"
    Keep keys stable: renaming a key removes and re-adds the tag.
  EOT
  type = map(object({
    tag                = string
    value              = string
    object_type        = string
    object_identifiers = list(string)
  }))
  default = {}

  # --- Names ---------------------------------------------------------------
  validation {
    condition     = alltrue([for a in values(var.assignments) : can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", a.tag))])
    error_message = "tag must be a plain tag name (e.g. PII_TYPE); database and schema are added for you."
  }

  validation {
    condition     = alltrue([for a in values(var.assignments) : length(trimspace(a.value)) > 0])
    error_message = "value must not be empty."
  }

  validation {
    condition     = alltrue([for a in values(var.assignments) : can(regex("^[A-Za-z]+( [A-Za-z]+)*$", a.object_type))])
    error_message = "object_type must be words like COLUMN, TABLE or MATERIALIZED VIEW."
  }

  # --- Identifiers ---------------------------------------------------------
  validation {
    condition     = alltrue([for a in values(var.assignments) : length(a.object_identifiers) > 0])
    error_message = "Each assignment needs at least one object identifier."
  }

  validation {
    condition = alltrue(flatten([
      for a in values(var.assignments) : [
        for id in a.object_identifiers : alltrue([
          for part in split(".", replace(id, "\"", "")) : can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", part))
        ])
      ]
    ]))
    error_message = "object_identifiers must be dotted plain identifiers, e.g. APP_DB.PUBLIC.CUSTOMERS.EMAIL."
  }

  # Catch the classic mistake: a column given as DB.SCHEMA.TABLE, a table
  # given as DB.SCHEMA, and so on. Types not listed here are not checked.
  validation {
    condition = alltrue(flatten([
      for a in values(var.assignments) : [
        for id in a.object_identifiers :
        lookup({
          COLUMN              = 4
          TABLE               = 3
          VIEW                = 3
          "MATERIALIZED VIEW" = 3
          "DYNAMIC TABLE"     = 3
          STAGE               = 3
          SCHEMA              = 2
          DATABASE            = 1
          WAREHOUSE           = 1
          ROLE                = 1
          USER                = 1
        }, upper(a.object_type), length(split(".", id))) == length(split(".", id))
      ]
    ]))
    error_message = "Wrong number of name parts for the object_type: COLUMN = DB.SCHEMA.TABLE.COLUMN, TABLE/VIEW = DB.SCHEMA.OBJECT, SCHEMA = DB.SCHEMA, DATABASE/WAREHOUSE/ROLE/USER = NAME."
  }

  validation {
    condition = alltrue([
      for a in values(var.assignments) :
      length(a.object_identifiers) == length(distinct([for id in a.object_identifiers : upper(replace(id, "\"", ""))]))
    ])
    error_message = "object_identifiers must not repeat within an assignment."
  }

  # --- Uniqueness ----------------------------------------------------------
  # The provider identifies an association by tag | value | object_type, so
  # two entries sharing that triple would fight over one resource.
  validation {
    condition = length(var.assignments) == length(distinct([
      for a in values(var.assignments) : "${upper(a.tag)}|${a.value}|${upper(a.object_type)}"
    ]))
    error_message = "Two assignments share the same tag + value + object_type. Merge their object_identifiers into one entry."
  }

  # One object can hold only one value per tag.
  validation {
    condition = length(flatten([
      for a in values(var.assignments) : [
        for id in a.object_identifiers : "${upper(a.tag)}|${upper(a.object_type)}|${upper(replace(id, "\"", ""))}"
      ]
    ])) == length(distinct(flatten([
      for a in values(var.assignments) : [
        for id in a.object_identifiers : "${upper(a.tag)}|${upper(a.object_type)}|${upper(replace(id, "\"", ""))}"
      ]
    ])))
    error_message = "An object is given two values for the same tag. An object can hold only one value per tag."
  }
}