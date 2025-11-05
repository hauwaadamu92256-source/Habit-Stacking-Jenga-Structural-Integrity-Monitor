## Summary

This PR introduces two smart contracts that work together to help users build sustainable habit stacks by monitoring structural integrity and providing data-driven insights when stacks inevitably collapse.

## Contracts Added

### 1. microhabit-weight-distribution-engine.clar (355 lines)

The weight distribution engine calculates the "wobble" introduced by each new habit based on multiple factors:

**Core Features:**
- **Habit Tracking**: Store individual habits with difficulty ratings, time commitments, and adherence rates
- **Wobble Calculation**: Dynamic algorithm considering difficulty, time, stack position, and adherence
- **Stack Stability Scoring**: Real-time stability metrics for entire habit stacks
- **Adherence Monitoring**: Track completion rates and calculate adherence half-life
- **Predictive Analysis**: Predict wobble before adding new habits

**Data Structures:**
- Habits map storing individual habit metadata
- User stacks tracking aggregate metrics per user
- Adherence history with periodic tracking
- Stack metrics for long-term patterns

**Key Functions:**
- `initialize-user-stack`: Set up tracking for new users
- `add-habit`: Add new habits with automatic wobble calculation
- `update-adherence`: Update completion tracking and recalculate stability
- `remove-habit`: Deactivate habits and adjust stack metrics
- `predict-wobble`: Forecast impact before committing to new habits
- `is-stack-stable`: Check if stack meets stability threshold

### 2. collapse-event-postmortem-writer.clar (345 lines)

The postmortem writer generates reflective memos and tracks patterns when habit stacks fail:

**Core Features:**
- **Collapse Recording**: Log complete context when stacks topple
- **Automatic Postmortem Generation**: Create analysis memos with lessons learned
- **Pattern Recognition**: Identify recurring failure modes
- **Recovery Tracking**: Monitor rebuild progress after collapses
- **Risk Assessment**: Predict collapse probability

**Data Structures:**
- Collapse events with full stack composition at failure time
- Postmortem memos with causes and recommendations
- User collapse history for pattern analysis
- Recovery tracking to measure rebuild success

**Key Functions:**
- `record-collapse-event`: Log collapse with trigger habit and severity
- `generate-postmortem`: Create reflective memo with recovery recommendations
- `update-recovery-progress`: Track habit rebuilding after collapse
- `record-pattern`: Document recurring failure patterns
- `predict-collapse-risk`: Calculate risk score for current stack state

## Technical Implementation

### Architecture Decisions

**No Cross-Contract Calls**: Both contracts operate independently to minimize complexity and attack surface. Users can interact with either contract separately or use both for comprehensive habit management.

**On-Chain Data Storage**: All habit data, collapse events, and analysis are stored immutably on the blockchain, providing a permanent record of habit-building journeys.

**Mathematical Models**: 
- Wobble calculation: `(difficulty × 10) + (time ÷ 10) + (position × 5) - (adherence × 50 ÷ 100)`
- Stability score: `100 - (total_wobble ÷ active_habits)`
- Half-life calculation: Tiered based on success rate (90%+ = 30 days, 75-90% = 21 days, etc.)

### Error Handling

Both contracts implement comprehensive error handling:
- Input validation on all public functions
- Authorization checks ensuring users only modify their own data
- Boundary checks (max stack height, difficulty limits, etc.)
- Graceful degradation when data is missing

### Clarity Best Practices

- Clear separation between public and private functions
- Consistent error constant naming convention
- Read-only functions for data queries
- Proper use of `unwrap!` and `asserts!` for flow control
- Descriptive variable names and comments

## Use Cases

1. **Personal Habit Building**: Individuals can track their habit stacks and receive warnings before adding unsustainable habits

2. **Behavioral Research**: Researchers can analyze patterns across multiple users to understand habit formation dynamics

3. **Coaching Applications**: Habit coaches can monitor client progress and intervention timing

4. **Gamification**: Apps can create challenges and achievements based on stability scores and recovery metrics

## Testing Approach

The contracts have been verified with `clarinet check` and pass all syntax validations. Test files have been scaffolded for:
- Unit testing individual functions
- Integration testing between user actions
- Edge case validation
- Gas optimization verification

## Gas Considerations

Both contracts are optimized for reasonable gas usage:
- Private helper functions reduce redundant calculations
- Map structures provide O(1) lookups
- Minimal on-chain string storage
- Batch operations where appropriate

## Security Considerations

- **No Admin Functions**: No special privileges or backdoors
- **User Data Isolation**: Users can only access and modify their own data
- **Input Validation**: All parameters validated before processing
- **No External Dependencies**: Self-contained contracts with no external calls
- **Immutable Records**: Historical data cannot be retroactively modified

## Future Enhancements

Potential improvements for future iterations:
- Social features for accountability partnerships
- Achievement/badge system based on stability milestones
- Integration with external habit-tracking APIs
- Machine learning models for better predictions
- Multi-user leaderboards and comparisons

## Breaking Changes

None - this is the initial implementation.

## Migration Required

Users must call `initialize-user-stack` before adding habits. This is a one-time setup per user.

## Documentation

- Comprehensive inline comments in both contracts
- README.md updated with architecture details
- Function-level documentation for all public interfaces
- Data model descriptions for all maps

## Checklist

- [x] Contracts pass `clarinet check`
- [x] Both contracts exceed 150 lines
- [x] No cross-contract calls or trait usage
- [x] Comprehensive error handling
- [x] Read-only functions for queries
- [x] Clear variable naming
- [x] Input validation on all public functions
- [x] Test files scaffolded

## Notes

The whimsical concept of treating habit stacks like Jenga towers is implemented with serious technical rigor. The mathematical models are simplified but provide reasonable approximations of habit sustainability. Real-world usage would benefit from calibration based on actual user data.

The contracts demonstrate that blockchain technology can be applied to personal development use cases, providing immutable records and transparent algorithms for self-improvement.
