# Test Patterns

Conventions for writing unit tests in Kotlin. Each section includes examples
and rationale.

---

## Fakes Over Mocks

### Never use mocking libraries

Use hand-written fakes with `var` delegate lambdas. Fakes are co-located with
their interface, annotated with `@VisibleForTesting`.

```kotlin
// Do this — fake with configurable behavior
@VisibleForTesting(otherwise = VisibleForTesting.NONE)
class FakeUserRepository(
  var getUser: (UserId) -> User? = { null },
  var saveUser: (User) -> Unit = {},
) : UserRepository {
  override fun getUser(id: UserId): User? = getUser(id)
  override fun saveUser(user: User) = saveUser(user)
}

// Usage in test
val fakeRepo = FakeUserRepository(
  getUser = { TEST_USER },
)
```

```kotlin
// Not this — mocking library
val mockRepo = mock<UserRepository>()
whenever(mockRepo.getUser(any())).thenReturn(TEST_USER)
```

**Rationale:** Fakes are real implementations with controlled behavior. They
catch interface changes at compile time. Mocks only verify call patterns and
can drift from real behavior.

---

## `underTest` Naming Convention

### Always name the subject under test `underTest`

Use `by lazy` only when constructor parameters need to change per test.

```kotlin
// Do this — simple case, direct init
class UserValidatorTest {
  private val underTest = UserValidator()

  @Test
  fun `validate - when email is empty - returns Invalid`() {
    val result = underTest.validate(email = "")
    assertThat(result).isEqualTo(ValidationResult.Invalid("Email required"))
  }
}

// Do this — lazy when params vary per test
class FetchUserUseCaseTest {
  private val fakeRepo = FakeUserRepository()
  private val underTest by lazy {
    FetchUserUseCase(repository = fakeRepo)
  }

  @Test
  fun `invoke - when user exists - returns Loaded`() {
    fakeRepo.getUser = { TEST_USER }
    // underTest is initialized here, after fakeRepo is configured
    val result = underTest(userId = TEST_USER_ID)
    // ...
  }
}
```

---

## Test Naming

### Format: `` `subject - when condition - expected outcome` ``

Use backtick-quoted names with three parts separated by ` - `.

```kotlin
// Do this
@Test
fun `validate - when email is empty - returns Invalid`() { ... }

@Test
fun `fetchUser - when cache miss - fetches from remote`() { ... }

@Test
fun `render - when state is Loading - shows spinner`() { ... }
```

```kotlin
// Not this
@Test
fun testValidateEmptyEmail() { ... }

@Test
fun `should return invalid when email is empty`() { ... }
```

---

## Google Truth for Assertions

### Use Truth's `assertThat` for all assertions

```kotlin
// Do this
assertThat(result).isEqualTo(expected)
assertThat(list).containsExactly(item1, item2)
assertThat(value).isNull()
assertThat(result).isInstanceOf(Success::class.java)

// Not this
assertEquals(expected, result)
assertTrue(list.contains(item1))
assertNull(value)
```

---

## Turbine for Flow Testing

### Use Turbine's `test {}` for Flow assertions

```kotlin
// Do this
@Test
fun `getUser - when cache hit - emits cached user`() = runTest {
  fakeDao.userFlow = flowOf(TEST_USER)

  underTest.getUser(userId = TEST_USER_ID).test {
    assertThat(awaitItem()).isEqualTo(
      RepositoryResult.Success(data = TEST_USER),
    )
    awaitComplete()
  }
}
```

---

## Single Assertion Per Test

### Assert entire objects, not individual fields

One assertion per test. Compare whole objects rather than checking fields one by one.

```kotlin
// Do this — assert the whole object
@Test
fun `createUser - returns user with normalized email`() {
  val result = underTest.createUser(
    name = "Alice",
    email = "  ALICE@Example.COM  ",
  )
  assertThat(result).isEqualTo(
    User(
      name = "Alice",
      email = "alice@example.com",
    ),
  )
}
```

```kotlin
// Not this — field-by-field assertions
@Test
fun `createUser - returns user with normalized email`() {
  val result = underTest.createUser(name = "Alice", email = "  ALICE@Example.COM  ")
  assertThat(result.name).isEqualTo("Alice")
  assertThat(result.email).isEqualTo("alice@example.com")
}
```

---

## Data-Driven Tests

### Use SNAKE_CASE constants for test data

Define test data as companion object constants in SNAKE_CASE. Never generate test
data dynamically.

```kotlin
class FetchUserUseCaseTest {
  companion object {
    private val TEST_USER_ID = UserId("user-123")
    private val TEST_USER = User(
      id = TEST_USER_ID,
      name = "Alice",
      email = "alice@example.com",
    )
    private val TEST_ERROR = AppError.NotFound(
      message = "User not found",
    )
  }

  // tests use these constants
}
```
