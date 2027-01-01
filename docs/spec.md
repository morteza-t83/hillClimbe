# Product Specification

The [assignment](assignment.md) is the authoritative source for requirements and grading. This document records the agreed decisions for Project 1. The [glossary](../GLOSSARY.md) defines game terms, and the [architecture document](architecture.md) describes how the game will be built.

## Scope

Build a 2D driving game with Flutter for Android. The player selects a vehicle and a terrain, uses the accelerator and brake to drive over uneven ground, collects coins and fuel, and tries to drive farther. Menus and gameplay are displayed in landscape orientation. The base interface is in Persian and uses a right-to-left layout.

The bonus scope includes English support and either a record ghost or a run replay. Players can change the language in settings. The app saves their selection and adjusts the layout direction of menus, messages, the shop, and results to match the language. The choice between a ghost and a replay will be made during implementation. Online multiplayer is outside the delivery scope.

## Driving Runs

- Each terrain has an endless track. Dirt Hills shuffles its eight sections on each attempt, including two moving plank bridges. The goal of a run is to improve the distance record.
- Acceleration, braking, collisions, and balance affect movement. Driving behavior must remain consistent across typical frame rates.
- Holding the brake on the ground engages reverse once the vehicle slows. In the air, the accelerator pitches the nose up and the brake pitches it down.
- The player can pick up fuel along the way. A sustained rollover, running out of fuel, or falling off the track ends the run. A brief rotation in midair alone does not count as a sustained rollover.
- The player can pause, resume, or restart from the game interface. Restarting begins a fresh run and preserves the player's coin balance.
- The on-screen counter shows the spendable coin balance. Each coin is added to the balance as soon as the player collects it. If the player starts with 40 coins and picks up 5, the counter shows 45 and the next run starts with those 45 coins.
- The app records the best distance separately for each vehicle–terrain combination. The buggy's record on ice is separate from the rally car's record on ice.
- The results screen shows the vehicle, terrain, distance, and coins earned in the run. Sharing passes this information as Persian text to the Android share sheet.

## Vehicles and Terrains

The selection screen shows each vehicle's top speed, acceleration, grip, and at least one other physical characteristic. Players must be able to feel these differences while driving.

| Vehicle | Base characteristics and expected advantage |
| --- | --- |
| Lightweight buggy | High acceleration and top speed, moderate grip, and low weight. Suited to dirt hills and more prone to sliding on ice. |
| Winter rally car | Moderate speed and acceleration, strong grip on ice, and a low center of gravity. Handles swamp depressions less well than the off-roader. |
| Big-wheel off-roader | Lower speed and acceleration, good grip in mud, and large wheels. Crosses swamp depressions more easily. |

| Terrain | Track shape and surface effects |
| --- | --- |
| Dirt hills | Repeated climbs and descents with standard grip. |
| Ice | Slopes and descents with a low-friction surface that makes vehicles slide more. |
| Swamp | Wide depressions and greater resistance to movement, making it harder to maintain speed. |

The player starts with the lightweight buggy and dirt hills. The other two vehicles and two terrains can be unlocked with coins.

## Shop and Progression

- The three upgrade categories are **engine, tires, and suspension**. Each has at least three purchasable levels. The shop shows the cost, current level, and effect of each upgrade.
- The engine improves acceleration and climbing ability. Tires reduce sliding, with a noticeable effect on ice. Suspension improves wheel contact on uneven ground and makes landings more stable.
- The level of each upgrade category is shared across all three vehicles and applied to their different base stats. If the player buys tire level 2, a vehicle unlocked later also benefits from that level.
- Players buy nitro with coins and activate it by pressing a button while driving. The interface shows the effect duration and remaining quantity.
- Players buy paint colors with coins. Paint costs significantly less than performance upgrades. Players can preview a color on the vehicle. Each color is purchased once, and the selected color is saved separately for each vehicle.
- When a purchase fails because of an insufficient balance or a maxed-out upgrade, the balance and progression stay the same. Repeated taps must not register the same purchase multiple times.

## Settings and Recovery

- Players can adjust music and sound effect volumes independently, mute the game, and save their settings.
- The coin balance, unlocked vehicles and terrains, upgrade levels, paint progress, remaining nitro, records, and settings persist after the app is closed and reopened.
- Design loading, empty, error, and retry states where applicable. Match the message and available action to the situation. For example, an empty record on a first attempt is expected, while a profile read failure should be explained to the player.

## Acceptance Criteria

1. The buggy and dirt hills are available on first launch. Unlocking a vehicle or terrain deducts the listed cost once, and the unlocked option remains available after reopening the app.
2. The buggy behaves differently on dirt and ice. A tire upgrade reduces sliding on ice and applies to newly unlocked vehicles.
3. A brief midair rotation does not end a run. Sustained rollover and fuel depletion lead to the results screen, and collecting fuel before it runs out lets the player continue.
4. Pausing and resuming preserve the current run. Restarting resets the run's distance and coin count while preserving the player's coin balance.
5. Repeated taps on a nitro purchase charge the player once. Activating nitro consumes one unit, and the effect duration is visible.
6. Once purchased, a paint color can also be selected for other vehicles. Each vehicle's selected color persists after relaunch.
7. Records for different vehicle–terrain combinations are independent. Sharing a result opens the Android share sheet with Persian text containing the details of that run.
8. Switching between English and Persian updates the text and layout direction of menus, the shop, messages, and results. The selected language persists after reopening the app.

## Open Implementation Decisions

- Prices for unlocking vehicles and terrains, prices for upgrades, nitro, and paint, the starting coin balance, coin and fuel pickup amounts, and pickup spacing.
- Exact vehicle stats, upgrade effects and the final number of purchasable levels subject to the minimum of three, the strength of terrain effects, and the threshold for a sustained rollover.
- Nitro duration and strength, and how reactivation works while nitro is active. Manual activation through a button is agreed.
- The exact number, length, and arrangement of track sections for the other terrains.
- The choice between a record ghost and a replay, visual design, exact control placement, and asset selection and license documentation.
