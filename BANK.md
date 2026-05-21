# Формальна специфікація банківської системи мовою RSL

## 1. Загальна модель

Специфікація описує стан банку як пару:

```rsl
Bank == bank(UserList, User →m AccountList)
```

Тобто банк містить:

- `UserList` - список користувачів;
- `User →m AccountList` - скінченне відображення від користувача до списку його рахунків.

Список користувачів зберігається явно, а не лише як область визначення мапи. Це дає окремий об'єкт стану банку, який можна перевіряти на узгодженість із мапою рахунків.

## 2. Абстрактні типи

```rsl
User,
AccountId
```

`User` не деталізується як запис з іменем, адресою чи іншими полями. У цій моделі користувач потрібен як абстрактний ідентифікований суб'єкт, якому належать рахунки. Персональні дані не впливають на правила поповнення, переказу або пошуку рахунку.

`AccountId` також лишається абстрактним. Для специфікації важливо не те, чи це число або рядок, а те, що ідентифікатор дозволяє відрізняти один рахунок від іншого.

Такий рівень абстракції робить модель чистішою: специфікуються лише властивості, необхідні для коректності банківських операцій.

## 3. Грошові типи

```rsl
Money  = Nat
Amount = {| n : Nat • n > 0 |}
```

`Money` задано як `Nat`, бо баланс рахунку в цій моделі є невід'ємною величиною. Це краще, ніж `Int`, оскільки невід'ємність балансу забезпечується типом, а не додатковим інваріантом.

`Amount` є підтипом натуральних чисел, більших за нуль. Це виключає беззмістовні операції поповнення або переказу на суму `0`.

Для переказу додатково задано передумову:

```rsl
balance(source_account) ≥ amount
```

Вона гарантує, що після списання баланс джерела не стане від'ємним.

Додаткові числові типи:

```rsl
Percent = {| p : Real • p ≥ 0.0 |}
Term    = {| t : Nat  • t > 0 |}
```

`Percent` моделює невід'ємну відсоткову ставку. `Term` моделює додатний строк депозиту або кредиту.

## 4. Тип рахунку

```rsl
Account ==
    current(AccountId, Money)
  | deposit(AccountId, Money, Percent, Term, Bool, Bool)
  | credit(AccountId, Money, Percent, Term, Bool, Money)
```

### Поточний рахунок

```rsl
current(AccountId, Money)
```

Містить ідентифікатор і баланс. Поточний рахунок можна поповнювати та використовувати як джерело переказу.

### Депозит

```rsl
deposit(AccountId, Money, Percent, Term, Bool, Bool)
```

Поля депозиту:

- `AccountId` - ідентифікатор;
- `Money` - баланс;
- `Percent` - відсоткова ставка;
- `Term` - строк;
- перший `Bool` - чи дозволено поповнення;
- другий `Bool` - чи дозволено зняття або переказ з депозиту.

### Кредит

```rsl
credit(AccountId, Money, Percent, Term, Bool, Money)
```

Поля кредиту:

- `AccountId` - ідентифікатор;
- `Money` - баланс;
- `Percent` - відсоткова ставка;
- `Term` - строк;
- `Bool` - чи дозволено поповнення;
- `Money` - кредитний ліміт.

Кредитний рахунок у цій моделі може бути поповнений, але не використовується як джерело переказу. Це фіксується функцією `can_withdraw`.

## 5. Функції доступу до банку

```rsl
users    : Bank → UserList
accounts : Bank → User →m AccountList
```

Аксіоми:

```rsl
∀ us : UserList, am : User →m AccountList •
  users(bank(us, am)) = us

∀ us : UserList, am : User →m AccountList •
  accounts(bank(us, am)) = am
```

Зміст:

- `users` повертає перший компонент стану банку;
- `accounts` повертає мапу користувачів на списки рахунків.

## 6. Функції доступу до рахунку

```rsl
account_id   : Account → AccountId
balance      : Account → Money
can_refill   : Account → Bool
can_withdraw : Account → Bool
```

### Ідентифікатор рахунку

Для кожного конструктора `account_id` повертає перше поле:

```rsl
account_id(current(id, money)) = id
account_id(deposit(id, money, percent, term, refill, withdraw)) = id
account_id(credit(id, money, percent, term, refill, limit)) = id
```

### Баланс рахунку

Для кожного конструктора `balance` повертає поле балансу:

```rsl
balance(current(id, money)) = money
balance(deposit(id, money, percent, term, refill, withdraw)) = money
balance(credit(id, money, percent, term, refill, limit)) = money
```

### Можливість поповнення

```rsl
can_refill(current(id, money)) = true
can_refill(deposit(id, money, percent, term, refill, withdraw)) = refill
can_refill(credit(id, money, percent, term, refill, limit)) = refill
```

Поточний рахунок завжди можна поповнити. Для депозиту і кредиту це визначається відповідним булевим полем.

### Можливість списання

```rsl
can_withdraw(current(id, money)) = true
can_withdraw(deposit(id, money, percent, term, refill, withdraw)) = withdraw
can_withdraw(credit(id, money, percent, term, refill, limit)) = false
```

Поточний рахунок завжди може бути джерелом переказу. Депозит може бути джерелом лише якщо це дозволено його параметром. Кредит у цій моделі не використовується як джерело переказу.

## 7. Ідентифікатори рахунків

```rsl
account_ids : AccountList → AccountId-set
```

Аксіома:

```rsl
∀ account_list : AccountList •
  account_ids(account_list) =
    { account_id(account) | account : Account •
        account ∈ elems account_list }
```

`account_ids` будує множину всіх ідентифікаторів рахунків зі списку. Оскільки результат є множиною, дублікати автоматично зливаються. Це використовується для перевірки унікальності.

## 8. Унікальність рахунків користувача

```rsl
has_unique_account_ids : AccountList → Bool
```

Аксіома:

```rsl
∀ account_list : AccountList •
  has_unique_account_ids(account_list) =
    len account_list = card account_ids(account_list)
```

Пояснення:

- `len account_list` - кількість рахунків у списку;
- `card account_ids(account_list)` - кількість різних ідентифікаторів;
- якщо ці значення рівні, то кожен рахунок має унікальний `AccountId`.

Цей інваріант потрібний для однозначності `get_account`. Без нього один користувач міг би мати два рахунки з однаковим ідентифікатором, і операції поповнення або переказу були б неоднозначними.

## 9. Інваріант коректного банку

```rsl
is_wf_bank : Bank → Bool
```

Аксіома:

```rsl
∀ b : Bank •
  is_wf_bank(b) =
    len users(b) = card elems users(b) ∧
    dom accounts(b) = elems users(b) ∧
    (∀ user : User •
      user ∈ elems users(b) ⇒
        has_unique_account_ids(accounts(b)(user)))
```

Інваріант складається з трьох перевірок.

### 9.1. Користувачі не дублюються

```rsl
len users(b) = card elems users(b)
```

`elems users(b)` перетворює список користувачів на множину. Якщо довжина списку дорівнює потужності цієї множини, то в списку немає повторів.

### 9.2. Мапа рахунків відповідає списку користувачів

```rsl
dom accounts(b) = elems users(b)
```

Це означає:

- кожен користувач зі списку має запис у мапі рахунків;
- у мапі рахунків немає користувачів, яких немає у списку користувачів.

### 9.3. Рахунки кожного користувача мають унікальні ідентифікатори

```rsl
∀ user : User •
  user ∈ elems users(b) ⇒
    has_unique_account_ids(accounts(b)(user))
```

Ця умова робить пошук рахунку за `AccountId` коректним для кожного користувача.

## 10. Перевірка наявності рахунку

```rsl
has_account : User × AccountId × Bank → Bool
```

Аксіома:

```rsl
∀ user : User, id : AccountId, b : Bank •
  has_account(user, id, b) =
    is_wf_bank(b) ∧
    user ∈ dom accounts(b) ∧
    id ∈ account_ids(accounts(b)(user))
```

Рахунок вважається наявним, якщо:

- стан банку коректний;
- користувач є у мапі рахунків;
- серед рахунків цього користувача є рахунок з потрібним ідентифікатором.

## 11. Отримання рахунку

```rsl
get_account : User × AccountId × Bank ⇸ Account
```

Це часткова функція. Вона визначена тільки тоді, коли рахунок існує.

Передумова:

```rsl
pre
  has_account(user, id, b)
```

Постумова:

```rsl
post
  account ∈ elems accounts(b)(user) ∧
  account_id(account) = id
```

Зміст: результатом є рахунок заданого користувача з заданим ідентифікатором. Однозначність результату забезпечується інваріантом `has_unique_account_ids`.

## 12. Зміна балансу рахунку

```rsl
set_balance : Account × Money → Account
```

Функція змінює тільки баланс. Ідентифікатор, тип рахунку та додаткові параметри зберігаються.

```rsl
set_balance(current(id, old), new) =
  current(id, new)
```

```rsl
set_balance(deposit(id, old, percent, term, refill, withdraw), new) =
  deposit(id, new, percent, term, refill, withdraw)
```

```rsl
set_balance(credit(id, old, percent, term, refill, limit), new) =
  credit(id, new, percent, term, refill, limit)
```

Ця функція використовується в `top_up` і `transfer`, щоб не дублювати логіку оновлення балансу для трьох видів рахунків.

## 13. Заміна рахунку у списку

```rsl
replace_account : Account × AccountList ⇸ AccountList
```

Функція замінює у списку рахунок з таким самим `AccountId`, як у нового рахунку.

Передумова:

```rsl
pre
  has_unique_account_ids(account_list) ∧
  account_id(account) ∈ account_ids(account_list)
```

Вона означає:

- у списку немає дубльованих ідентифікаторів;
- рахунок з потрібним ідентифікатором справді існує.

Постумова:

```rsl
post
  len new_account_list = len account_list ∧
  account_ids(new_account_list) = account_ids(account_list) ∧
  has_unique_account_ids(new_account_list) ∧
  account ∈ elems new_account_list ∧
  (∀ old_account : Account •
    old_account ∈ elems account_list ∧
    account_id(old_account) ≠ account_id(account) ⇒
      old_account ∈ elems new_account_list)
```

Гарантії після заміни:

- кількість рахунків не змінюється;
- множина ідентифікаторів не змінюється;
- унікальність ідентифікаторів зберігається;
- новий рахунок входить до нового списку;
- усі інші рахунки залишаються в списку.

## 14. Поповнення рахунку

```rsl
top_up : User × AccountId × Amount × Bank ⇸ Bank
```

Операція поповнює один рахунок користувача.

Передумова:

```rsl
pre
  has_account(user, id, b) ∧
  can_refill(get_account(user, id, b))
```

Поповнення дозволене лише якщо:

- рахунок існує;
- рахунок допускає поповнення.

Постумова:

```rsl
post
  b₂ =
    bank(
      users(b),
      accounts(b) †
        [user ↦
          replace_account(
            set_balance(
              get_account(user, id, b),
              balance(get_account(user, id, b)) + amount),
            accounts(b)(user))]) ∧
  is_wf_bank(b₂)
```

Після виконання:

- список користувачів не змінюється;
- змінюється тільки список рахунків одного користувача;
- у цьому списку замінюється тільки один рахунок;
- баланс цього рахунку збільшується на `amount`;
- новий стан банку залишається коректним.

Позначення `† [user ↦ ...]` означає оновлення мапи: для ключа `user` задається нове значення, інші ключі не змінюються.

## 15. Переказ коштів

```rsl
transfer : User × AccountId × User × AccountId × Amount × Bank ⇸ Bank
```

Операція переказує кошти з одного рахунку на інший.

Передумова:

```rsl
pre
  has_account(source_user, source_id, b) ∧
  has_account(target_user, target_id, b) ∧
  (source_user ≠ target_user ∨ source_id ≠ target_id) ∧
  can_withdraw(get_account(source_user, source_id, b)) ∧
  can_refill(get_account(target_user, target_id, b)) ∧
  balance(get_account(source_user, source_id, b)) ≥ amount
```

Переказ дозволений лише якщо:

- рахунок-джерело існує;
- рахунок-одержувач існує;
- джерело й одержувач не є одним і тим самим рахунком;
- з рахунку-джерела дозволено списання;
- рахунок-одержувач дозволяє поповнення;
- на рахунку-джерелі достатньо коштів.

Постумова використовує проміжний стан `b₁`:

```rsl
post
  ∃ b₁ : Bank •
    b₁ =
      bank(
        users(b),
        accounts(b) †
          [source_user ↦
            replace_account(
              set_balance(
                get_account(source_user, source_id, b),
                balance(get_account(source_user, source_id, b)) - amount),
              accounts(b)(source_user))]) ∧
    is_wf_bank(b₁) ∧
    b₂ =
      bank(
        users(b₁),
        accounts(b₁) †
          [target_user ↦
            replace_account(
              set_balance(
                get_account(target_user, target_id, b₁),
                balance(get_account(target_user, target_id, b₁)) + amount),
              accounts(b₁)(target_user))]) ∧
    is_wf_bank(b₂)
```

Зміст постумови:

- спочатку формується `b₁`, де з рахунку-джерела списано `amount`;
- потім формується `b₂`, де на рахунок-одержувач зараховано `amount`;
- після списання стан `b₁` коректний;
- після зарахування стан `b₂` також коректний.

Розбиття на проміжний стан робить специфікацію переказу зрозумілою: переказ є послідовністю двох змін балансу, але з єдиним фінальним результатом.

## 16. Основні гарантії специфікації

Специфікація гарантує такі властивості:

- користувачі в банку не дублюються;
- кожен користувач зі списку має запис у мапі рахунків;
- у мапі рахунків немає зайвих користувачів;
- рахунки одного користувача мають унікальні ідентифікатори;
- пошук рахунку за ідентифікатором є однозначним;
- поповнення не може бути виконане для неіснуючого рахунку;
- поповнення не може бути виконане, якщо рахунок його не дозволяє;
- переказ не може бути виконаний з неіснуючого рахунку або на неіснуючий рахунок;
- переказ не може бути виконаний із рахунку на той самий рахунок;
- переказ не може порушити невід'ємність балансу;
- після `top_up` і `transfer` стан банку залишається коректним.

## 17. Підсумок

Модель є абстрактною, але достатньо строгою. Вона не описує персональні дані користувачів, історію транзакцій або нарахування відсотків, бо ці елементи не впливають на формальну коректність операцій поповнення і переказу.

Ключова частина специфікації зосереджена на структурній цілісності банку: узгодженості списку користувачів з мапою рахунків, унікальності ідентифікаторів рахунків, частковості небезпечних операцій і збереженні коректного стану після змін.
