# Kotlin Coding Style

Conventions for writing clean, idiomatic Kotlin code. Each section includes a brief
explanation, "Do this" / "Not this" examples, and a rationale.

---

## KDoc

Automatically add standard KDoc to every new public or internal class, method, object,
sealed interface, and sealed class. Use standard KDoc conventions — brief description
of what it does, elaborate only to explain *why* when not obvious from the name.

Private members do not require KDoc unless the logic is non-obvious.

When editing existing code, if you encounter a public type or method missing KDoc,
**do not add it automatically**. Report it so the user can decide whether to address
it now or as follow-up work.

---

## Function Declaration and Bodies

Use expression body (`=`) for single expressions. Use block body (`{}`) for multiple
statements or side effects.

All functions must have an explicit return type. No exceptions — including single-line
expression bodies and private functions.

---

## Null Handling

### Prefer safe calls and Elvis over `if` checks

Use `?.let {}` for transformations and `?:` for defaults. Prefer `if (x != null)` when
you need the non-null value in a larger scope or multiple statements.

```kotlin
// Do this — safe call for simple transform
val displayName = user?.name?.uppercase()

// Do this — Elvis for default
val timeout = config?.timeoutMs ?: DEFAULT_TIMEOUT_MS

// Do this — if-check when you need the value in scope
val user = getUser()
if (user != null) {
  updateProfile(user.name, user.email)
  logAccess(user.id)
}
```

```kotlin
// Not this — let for multi-statement blocks (harder to read)
getUser()?.let { user ->
  updateProfile(user.name, user.email)
  logAccess(user.id)
}
```

### Null checks 

Never use `!!`. Design out nullability instead. If a value truly cannot be null at a point in code,
restructure so the type system reflects that.

```kotlin
// Not this
val name = user!!.name

// Do this — restructure to avoid nullability
fun processUser(user: User) {  // non-null parameter
  val name = user.name
}
```

`requireNotNull` / `checkNotNull` — Are only acceptable in Fakes and in Test classes only. Never use them in production code.

## Collections

### Use `Collection<T>` in API signatures

Expose `Collection<T>` at API boundaries. Use `List<T>` only when ordering matters
to the caller.

```kotlin
// Do this
fun getActiveUsers(): Collection<User>

// Do this — when order matters
fun getRecentMessages(limit: Int): List<Message>
```

### Immutable by default

Use `listOf`, `mapOf`, `setOf` for construction. Use `buildList` / `buildMap` for
complex construction logic.

```kotlin
// Do this
val permissions = setOf(Permission.READ, Permission.WRITE)

// Do this — complex construction
val userMap = buildMap {
  for (user in users) {
    put(user.id, user)
  }
  putAll(additionalUsers.associateBy { it.id })
}
```

```kotlin
// Not this — mutable when immutable suffices
val permissions = mutableSetOf<Permission>()
permissions.add(Permission.READ)
permissions.add(Permission.WRITE)
```

---

## Named Parameters

Use named parameters when calling functions with 2 or more arguments. Single-argument
calls do not require named parameters.

---

## Trailing Commas

Always include trailing commas on all multi-line parameter lists:
```kotlin
fun configure(
  host: String,
  port: Int,
  useTls: Boolean,  // trailing comma
) {
  // ...
}
```

**Rationale:** Trailing commas produce cleaner diffs — adding a new parameter only
changes one line instead of two.

---

## Concision Functions

### Scope functions: when to use each

| Function | Use When | Receiver/It |
|----------|----------|-------------|
| `let` | Null-safe transform, narrow scope | `it` |
| `run` | Compute a result from an object | `this` |
| `with` | Group calls on an object (non-null) | `this` |
| `apply` | Configure an object, return it | `this` |
| `also` | Side effect, return original | `it` |

```kotlin
// Do this — apply for configuration
val paint = Paint().apply {
  color = Color.RED
  strokeWidth = 2f
  isAntiAlias = true
}

// Do this — let for null-safe transform
val length = name?.let { it.trim().length }

// Do this — also for side effects
val user = createUser(name).also { analytics.trackCreation(it.id) }
```

Never chain scope functions as it destroys readability. Extract to named variables instead.

```kotlin
// Not this
getUser()?.let { it.profile }?.run { formatName() }?.also { log(it) }

// Do this
val profile = getUser()?.profile ?: return
val formattedName = profile.formatName()
log(formattedName)
```
---

## When Clause

Exhaustive switching in `when` clause on a sealed type, list every case. No `else` branches.

```kotlin
// Do this — exhaustive, no else
sealed interface LoadState {
  data object Loading : LoadState
  data class Loaded(val data: Data) : LoadState
  data class Error(val error: AppError) : LoadState
}

fun render(state: LoadState) = when (state) {
  is LoadState.Loading -> showLoading()
  is LoadState.Loaded -> showData(state.data)
  is LoadState.Error -> showError(state.error)
}
```
---

## Suppress Annotations

When complexity is necessary, suppress explicitly with all relevant rules:
```kotlin
@Suppress("LargeClass")
class DetailPresenter ...

@Suppress("LongMethod", "CyclomaticComplexMethod")
@Composable
override fun present(): DetailState { ... }
```

### Never suppress warnings globally

Apply `@Suppress` at the narrowest possible scope — on the expression, statement,
or function, never at file or class level.

```kotlin
// Not this
@file:Suppress("UNCHECKED_CAST")

// Do this — on the specific expression
@Suppress("UNCHECKED_CAST") // Safe: guaranteed by API contract
val items = rawList as List<Item>
```

---

## Class Structure

### Ordering within a class

Follow this order:

1. Properties (`val` / `var`)
2. Init blocks
3. Secondary constructors
4. Public methods
5. Internal methods
6. Private methods
7. Companion object
8. `@CircuitInject` factory interface (always last)

### Constants

Private constants belong at file level, outside the class. Public constants belong in
the `companion object` of the public interface, not in the implementation class.

```kotlin
// Do this — private constant at file level
private const val CACHE_TTL_MS = 60_000L

class UserRepositoryImpl @Inject constructor(...) : UserRepository {
  // uses CACHE_TTL_MS directly
}

// Do this — public constant in the interface's companion object
interface UserRepository {
  companion object {
    const val MAX_PAGE_SIZE = 100
  }
}
```

### Sealed interfaces for type hierarchies

Prefer sealed interfaces over sealed classes. Use sealed classes only when you need
shared state in the base type.

```kotlin
// Do this — sealed interface
sealed interface NetworkResult<out T> {
  data class Success<T>(val data: T) : NetworkResult<T>
  data class Error(val code: Int, val message: String) : NetworkResult<Nothing>
  data object Loading : NetworkResult<Nothing>
}
```