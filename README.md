# snowflake_tag_association_module

Attaches existing Snowflake tags to existing objects, one
`snowflake_tag_association` per entry in `assignments`.

## Inputs
| Name | Type | Default | Notes |
|---|---|---|---|
| `tag_database` | string | (required) | Where the tags live in THIS account (secondary DB in the data account) |
| `tag_schema` | string | `TAGS` | |
| `assignments` | map(object) | `{}` | See below |

Each assignment:
| Field | Example |
|---|---|
| `tag` | `PII_TYPE` |
| `value` | `EMAIL` |
| `object_type` | `COLUMN` |
| `object_identifiers` | `["APP_DB.PUBLIC.CUSTOMERS.EMAIL"]` |

Names are upper-cased and quoted for you. Objects created with quoted
lower/mixed-case names will not match.

## Rules (enforced at validate)
- One entry per tag + value + object_type: group objects that share them.
- An object can hold only one value per tag.
- Name parts must match the type (COLUMN = 4, TABLE/VIEW = 3, SCHEMA = 2, ...).

## Does not
- Create tags (use the tag module).
- Create or manage the objects being tagged, ever.

## Privileges
The role needs USAGE on the tag's database and schema, plus either
`APPLY TAG` on the account, or `APPLY` on the tag and ownership of the
object.

## Safety
Removing an entry (or an identifier from a list) unsets the tag. If the
tag carries masking policies, those objects are unmasked immediately.

## Do not mix with Flyway
Only one tool should set tags on a given object. If Flyway tags it,
leave it out of here.