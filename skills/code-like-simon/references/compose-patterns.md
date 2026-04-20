# Compose UI Patterns

Conventions for writing Jetpack Compose UI code. Each section includes examples
and rationale.

---

## State Hoisting

### Stateless composables with state hoisted to the caller

Composables should receive state as parameters and notify the caller of events
via callbacks. This makes composables reusable, testable, and previewable.

```kotlin
// Do this — stateless composable
@Composable
fun UserProfile(
  name: String,
  email: String,
  onEditClick: () -> Unit,
  modifier: Modifier = Modifier,
) {
  Column(modifier = modifier) {
    Text(text = name)
    Text(text = email)
    Button(onClick = onEditClick) {
      Text("Edit")
    }
  }
}
```

```kotlin
// Not this — state managed inside the composable
@Composable
fun UserProfile(userId: UserId) {
  val viewModel = viewModel<UserProfileViewModel>()
  val state by viewModel.state.collectAsState()
  // tightly coupled to ViewModel, not previewable
}
```

---

## Modifier Conventions

### Modifier as first optional parameter with default

Every composable that emits UI should accept a `Modifier` parameter. It should be
the first optional parameter and default to `Modifier`.

```kotlin
// Do this
@Composable
fun StatusBadge(
  status: Status,          // required params first
  modifier: Modifier = Modifier,  // first optional param
  textStyle: TextStyle = MaterialTheme.typography.labelSmall,
) {
  // always apply modifier to the root element
  Box(modifier = modifier) {
    Text(text = status.label, style = textStyle)
  }
}
```

```kotlin
// Not this — Modifier buried or missing
@Composable
fun StatusBadge(
  status: Status,
  textStyle: TextStyle = MaterialTheme.typography.labelSmall,
  modifier: Modifier = Modifier,  // wrong position
)
```

---

## Slot-Based API Design

### Use composable lambdas for flexible content areas

When a composable has content regions that vary by caller, expose them as
composable lambda parameters (slots).

```kotlin
// Do this — slots for flexible content
@Composable
fun Card(
  modifier: Modifier = Modifier,
  header: @Composable () -> Unit,
  content: @Composable () -> Unit,
  footer: @Composable (() -> Unit)? = null,
) {
  Column(modifier = modifier) {
    header()
    content()
    footer?.invoke()
  }
}

// Usage
Card(
  header = { Text("Title") },
  content = { UserDetails(user) },
  footer = { ActionButtons(onSave, onCancel) },
)
```

---

## Preview Annotations

### Every top-level composable must have a preview

Every public or internal `@Composable` function that emits UI must have at least
one corresponding `@Preview` function in the same file. This ensures composables
are visually verifiable without running the full app.

### Use `@PreviewLightDark` by default

Use `@PreviewLightDark` instead of separate `@Preview` annotations for light and
dark mode. Add `@PreviewFontScale` when the composable is font-sensitive (e.g.,
text-heavy layouts, accessibility-critical components).

### Wrap with `PreviewSlackTheme { Surface { ... } }`

All previews must wrap content in `PreviewSlackTheme` with a `Surface` inside.
This ensures correct theming and background colors in both light and dark previews.

### All preview functions are `private`

Preview functions exist only for tooling — they should never be called from
production code.

```kotlin
// Do this — standard preview
@PreviewLightDark
@Composable
private fun StatusBadgePreview() {
  PreviewSlackTheme {
    Surface {
      StatusBadge(status = Status.Active)
    }
  }
}

// Do this — multiple previews for different states
@PreviewLightDark
@Composable
private fun StatusBadgeErrorPreview() {
  PreviewSlackTheme {
    Surface {
      StatusBadge(status = Status.Error(message = "Connection lost"))
    }
  }
}

// Do this — add @PreviewFontScale for font-sensitive composables
@PreviewLightDark
@PreviewFontScale
@Composable
private fun TextInputFieldPreview() {
  PreviewSlackTheme {
    Surface {
      TextInputField(
        label = "Name",
        value = "Alice",
        onValueChange = {},
      )
    }
  }
}
```

```kotlin
// Not this — separate @Preview annotations for light/dark
@Preview(name = "Default", showBackground = true)
@Preview(name = "Dark Mode", showBackground = true, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun StatusBadgePreview() {
  AppTheme {
    StatusBadge(status = Status.Active)
  }
}
```

### Required imports

```kotlin
import androidx.compose.material3.Surface
import androidx.compose.ui.tooling.preview.PreviewLightDark
import androidx.compose.ui.tooling.preview.PreviewFontScale  // when needed
import slack.kit.usertheme.PreviewSlackTheme
```

---

## SKDimen Design Tokens

### Use SKDimen constants instead of literal dp values

All spacing, padding, and corner radius values in Compose UI must use constants from
`SKDimen` (`slack.kit.usertheme.SKDimen`) rather than hardcoded `.dp` literals. This
ensures consistency with the design system and makes global spacing changes possible.

```kotlin
import slack.kit.usertheme.SKDimen
```

### Spacing

The spacing scale is based on `spacing100 = 16.dp` as the 100% baseline. Use
`SKDimen.spacingXY` for all padding, spacers, gaps, and offsets.

```kotlin
// Do this — design tokens
Column(
  modifier = modifier.padding(SKDimen.spacing100),
  verticalArrangement = Arrangement.spacedBy(SKDimen.spacing50),
) {
  Text(text = title)
  Spacer(modifier = Modifier.height(SKDimen.spacing75))
  Text(text = subtitle)
}
```

```kotlin
// Not this — hardcoded dp values
Column(
  modifier = modifier.padding(16.dp),
  verticalArrangement = Arrangement.spacedBy(8.dp),
) {
  Text(text = title)
  Spacer(modifier = Modifier.height(12.dp))
  Text(text = subtitle)
}
```

Directional padding uses the same tokens:

```kotlin
Modifier.padding(
  horizontal = SKDimen.spacing100,
  vertical = SKDimen.spacing50,
)

Modifier.padding(
  start = SKDimen.spacing100,
  top = SKDimen.spacing50,
  end = SKDimen.spacing100,
  bottom = SKDimen.spacing75,
)
```

#### Spacing quick reference

| Token | Value |
|-------|-------|
| `spacing0` | 0.dp |
| `spacing10` | 1.6.dp |
| `spacing12_5` | 2.dp |
| `spacing25` | 4.dp |
| `spacing37_5` | 6.dp |
| `spacing50` | 8.dp |
| `spacing62_5` | 10.dp |
| `spacing75` | 12.dp |
| `spacing100` | 16.dp |
| `spacing125` | 20.dp |
| `spacing150` | 24.dp |
| `spacing175` | 28.dp |
| `spacing200` | 32.dp |
| `spacing225` | 36.dp |
| `spacing250` | 40.dp |
| `spacing300` | 48.dp |
| `spacing325` | 52.dp |
| `spacing350` | 56.dp |
| `spacing400` | 64.dp |
| `spacing450` | 72.dp |

### Corner Radius

The corner radius scale is based on `cornerRadius100 = 16.dp` as the 100% baseline.
Use `SKDimen.cornerRadiusXY` in `RoundedCornerShape()` calls.

```kotlin
// Do this — design token
Card(
  shape = RoundedCornerShape(SKDimen.cornerRadius50),
  modifier = modifier.padding(SKDimen.spacing100),
) {
  content()
}
```

```kotlin
// Not this — hardcoded dp value
Card(
  shape = RoundedCornerShape(8.dp),
  modifier = modifier.padding(16.dp),
) {
  content()
}
```

#### Corner radius quick reference

| Token | Value |
|-------|-------|
| `cornerRadius12_5` | 2.dp |
| `cornerRadius25` | 4.dp |
| `cornerRadius37_5` | 6.dp |
| `cornerRadius50` | 8.dp |
| `cornerRadius62_5` | 10.dp |
| `cornerRadius75` | 12.dp |
| `cornerRadius87_5` | 14.dp |
| `cornerRadius100` | 16.dp |
| `cornerRadius200` | 32.dp |

### Button and List Icon Sizing

For button dimensions (min height, padding, icon size, corner radius) and list icon
sizing, prefer the dedicated `SKDimen.skButton*` and `SKDimen.skList*` constants
before falling back to general spacing tokens or literal values. These are scoped by
component size (`Small`, `Medium`, `Large`).

Examples: `skButtonSmallMinHeight`, `skButtonMediumCornerRadius`,
`skButtonLargeIconSize`, `skButtonLargeIconSpacing`,
`skListIconFontSizeSp`, `skListIconEmojiSizeSp`.

Full definitions are in `SKDimen.kt` — check there for the complete set.

---

## Stable and Immutable Annotations

### Use `@Immutable` and `@Stable` for performance

Mark data classes passed to composables as `@Immutable` when all properties are
truly immutable. Use `@Stable` when the class has observable mutable state.

```kotlin
// Do this — immutable model
@Immutable
data class UserProfile(
  val name: String,
  val avatarUrl: String,
  val isOnline: Boolean,
)

// Do this — stable when it has observable state
@Stable
class CounterState(initialCount: Int) {
  var count by mutableStateOf(initialCount)
}
```

**Rationale:** These annotations help the Compose compiler skip recomposition when
inputs haven't changed, improving performance.
