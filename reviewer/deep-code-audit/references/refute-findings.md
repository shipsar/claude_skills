# Refute every finding

Assume the claim is wrong and look for the reason. A finding that survives an honest attempt is worth the reader's time.

## The five questions

Answer each from source you have opened, with a file and line. If you can't show it, the answer isn't yes.

1. **Is it there?** The code does what the claim says, at this commit. Read the whole function, not the quoted line.
2. **Does it ship?** It runs in a release. Test helpers, developer scripts and unmounted routes don't count.
3. **Can it be reached?** Name who supplies the input or timing, and trace the path from the entry point. For a bug with no attacker, name the normal situation that causes it.
4. **Is it unguarded?** Look for the control elsewhere: router middleware, a schema, the called service, a database constraint or policy, an outer transaction, a framework default.
5. **Does it matter?** Name what is lost, exposed or wrong, and for whom. Compare it with what that actor can already do.

Five yes answers make it **confirmed**. A no makes it **rejected**. If the answer lies outside the repository, such as a deployed setting, it **needs a fact**: say exactly which.

## Common reasons to reject

- The guard is one layer up or down.
- Only someone who already has more power can trigger it.
- The behaviour is documented and intended.
- The code has no caller.
- The advisory covers a function this project never uses.
- The type system or a database constraint makes the state impossible.

## Common wrong reasons to reject

- "An internal user would have to do it." Insiders and stolen accounts are real; lower the severity instead.
- "A comment says it is handled." Open the handler.
- "It only happens under load." Load is normal.
- "The tests pass." Check that a test covers this case.
- "It has always been like this."

## Severity

Start with what the evidence shows, then lower it one step for each demanding precondition. Raise it only for proven reach.

| Severity | Test |
| --- | --- |
| Critical | anyone, or any ordinary user, can take control, read many customers' data, or corrupt money or records at scale |
| High | one customer's data or money is exposed or wrong in realistic use |
| Medium | it needs an unusual condition, or the damage is limited and recoverable |
| Low | hardening, or small damage |

If the fix would cost more than the defect, say so and let the owner decide.
