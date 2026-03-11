## ============================================================================
## MySQL Error Support
## ============================================================================

import harding/core/types

proc mysqlErrorPlaceholder*(): NodeValue {.nimcall.} =
  ## Placeholder module so the package can import ./error.
  return nilValue()
