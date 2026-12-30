# Catalogue of characters and animations

Generated from `src/catalog.gd` by `tools/catalog.gd`: do not edit by hand.

Every animation has a unique code, for example **Z04.A32** = Junior Developer, jump over the obstacle. Numbers A01 to A29 and A40 upwards are shared:
same number, same movement for every character. A31 (gait), A32 (action) and A33 (second action) belong to that character only.
To see them up close: menu, *Developer mode*, *Character review*.

## Characters

| code | name | from floor | description |
|---|---|---|---|
| **Z01** | CEO | 5 and 10 | Imposing man, grey hair combed back, torn black pinstripe suit, burgundy tie. The boss of floors 5 and 10: a quarter taller than the others, slow to bring down, points at a player and hurls the whole horde at them. Below half health he flies into a rage and speeds up. |
| **Z02** | Director | 8 | Woman in a blue suit, light blue shirt, dark bob. Fragile but dangerous: raises her arms, screams and makes everyone nearby run. |
| **Z03** | Manager | 5 | Very fat, bald man, stained white shirt, dark tie. Slow: vomits a pool of acid in front of him and explodes when he dies. |
| **Z04** | Junior Developer | 1 | Thin young man, curly black hair, burgundy hoodie, jeans and trainers. Runs, is fragile, jumps over desks and low barricades. |
| **Z05** | Developer | 7 | Small woman, black bob, grey-green cardigan, ripped jeans. Looks for traps, crouches and disarms them. |
| **Z06** | Accountant | 6 | Elderly woman, grey hair tied up, plum cardigan, black trousers. Grabs a player and holds on until somebody shoots her. |
| **Z07** | Clerk | 1 | Elderly man, grey hair, brown jumper over a shirt, grey trousers. The common zombie, present on every floor, in several clothing colours. No special action. |
| **Z08** | Janitor | 3 | Huge, muscular man, short hair, olive green uniform. Very tough: lifts chairs, plants, partitions and cabinets and throws them; smashes furniture quickly. |
| **Z09** | Cleaner | 2 | Sturdy woman, red hair tied up, light blue overall and blue trousers. Spills water: wet floor is slippery, but it carries electricity. |
| **Z10** | Security Guard | 4 | Athletic man, short dark hair, midnight blue uniform, pistol in the right hand. Shoots at random, without aiming, and hits other zombies too. After eight shots he throws the weapon away. |

The **crawler** is not a character of its own: from floor 2, any zombie on duty can arrive crawling (A11).

## Shared animations

Put the character in front for the full code: Z01.A14, Z07.A14...

| number | name | description | who uses it in the game |
|---|---|---|---|
| **A01** | Idle | Standing still, hunched, swaying on the spot and breathing. The pose for when it cannot move forward. | everyone |
| **A02** | Walk | Basic shuffling step, torso bent forward and arms in front of the chest. | everyone except Z01, Z03, Z08 |
| **A03** | Run | Full run, torso forward. | everyone except Z01, Z03, Z08 |
| **A04** | Basic hit | Stretches out both arms and hits whoever is in front. The damage lands halfway through. | everyone |
| **A05** | Stunned | Feels the hit: bends over, staggers on the spot and shakes its head. | everyone |
| **A06** | Death: slow collapse | Staggers, gives way and slumps to the ground. | everyone |
| **A07** | Limping walk | Limps heavily, dragging the right leg, arms dangling. | everyone except Z01, Z03, Z08 |
| **A08** | Arms-out walk | Staggers forward with arms outstretched, ready to grab. | everyone except Z01, Z03, Z08 |
| **A09** | Swerving walk | Unsteady, torso swinging right and left. | everyone except Z01, Z03, Z08 |
| **A10** | Hunched run | Runs bent far forward, arms stretched out behind. | everyone except Z01, Z03, Z08 |
| **A11** | Crawl | Drags itself along the ground with its arms. This is the crawler: it can be anyone on duty on that floor. | everyone except Z01 |
| **A12** | Swipe | Lashes out with both arms at whoever is in front. | everyone |
| **A13** | Bite | Opens its mouth wide, grabs the shoulders, bites the neck and tears. | everyone |
| **A14** | Fists on the door | Hammers the door or tall furniture with one punch after another. | everyone |
| **A15** | Scratches | Bent over, claws with one hand after the other at the face of a counter, a sofa or toppled furniture. | everyone |
| **A16** | Shoulder to the door | Throws its weight against the door, several times. | everyone |
| **A17** | Fists on tall furniture | Raises both fists above its head and brings them down together on tall furniture or on the door. | everyone |
| **A18** | Shoulder charge | Backs up for a run and rams with the shoulder; then again. | everyone |
| **A19** | Shove | Plants its hands with straight arms and pushes with the whole body leaning in. | everyone |
| **A20** | Fists on low furniture | Bent over, hits the desktop again and again with both fists. | everyone |
| **A21** | Reach over the obstacle | One hand planted on the top, the other reaching for whoever is on the other side. | everyone |
| **A22** | Kick | Kicks the furniture with the right leg. | everyone |
| **A23** | Trip | Trips, lurches forward with arms flailing and finds its balance again. | everyone |
| **A24** | Trip and fall | Trips, falls forward on hands and knees and gets up again. | everyone |
| **A25** | Electrocuted | Stiff, shaking all over: electricity is running through it (electric floor, electric weapon). | everyone |
| **A26** | Knocked down | Thrown on its back, then gets up (oil, tripwire). | everyone |
| **A27** | Death: backwards | Hit in the chest, falls on its back and stays down. | everyone |
| **A28** | Death: legs give way | The legs give way and it crumples on the spot. | everyone |
| **A29** | Death: spin | Hit in the shoulder, spins around and falls on its side. | everyone |
| **A40** | Dragging walk | Very slow: the feet barely leave the ground, head down, arms limp. | Z07, Z09, Z10 |
| **A41** | Crumpled walk | Slow, bent almost double, knees flexed and hands gathered in front of the face. | Z02, Z06, Z07, Z09, Z10 |
| **A42** | Stiff walk | Wooden step, torso leaning forward and arms almost still. | everyone except Z01, Z03, Z08 |
| **A43** | Hunchback walk | Very bent back, arms dangling in front of the knees. | everyone except Z01, Z03, Z08 |
| **A44** | Jerky walk | Nervous step, with twitching head and shoulders. | everyone except Z01, Z03, Z08 |
| **A45** | Stumbling walk | Quick and unsteady: it seems to fall at every step. | everyone except Z01, Z03, Z08 |
| **A46** | Predator step | Quick, knees bent, arms half raised and ready to grab. | everyone except Z01, Z03, Z08 |
| **A47** | Purposeful step | Fast and determined, leaning forward. | everyone except Z01, Z03, Z08 |
| **A48** | On all fours | Moves quickly on hands and knees, like an animal. | everyone except Z01, Z03, Z08 |
| **A50** | Clumsy jog | Heavy, uneven trot, arms hanging dead along its sides. | everyone except Z01, Z03, Z08 |
| **A51** | Limping run | Runs with a limp, one hand on the belly and the other held wide for balance. | everyone except Z01, Z03, Z08 |
| **A52** | Swerving run | Runs off balance, arms spread wide, rising and falling. | everyone except Z01, Z03, Z08 |
| **A53** | Hands-out run | Gives chase with arms stretched forward and fingers like claws. | everyone except Z01, Z03, Z08 |
| **A54** | Frantic run | Runs all over the place, waving its arms above its head. | everyone except Z01, Z03, Z08 |
| **A55** | Sprint | Run at top speed, clenched fists pumping like a sprinter. | everyone except Z01, Z03, Z08 |

## Gaits, from slowest to fastest

Natural speed; in the game each one adapts by about a quarter either way.

| number | name | m/s |
|---|---|---|
| **A40** | Dragging walk | 0.45 |
| **A41** | Crumpled walk | 0.60 |
| **A02** | Walk | 0.64 |
| **A42** | Stiff walk | 0.75 |
| **A07** | Limping walk | 0.80 |
| **A43** | Hunchback walk | 0.90 |
| **A08** | Arms-out walk | 1.01 |
| **A09** | Swerving walk | 1.01 |
| **A44** | Jerky walk | 1.10 |
| **A45** | Stumbling walk | 1.30 |
| **A48** | On all fours | 1.45 |
| **A46** | Predator step | 1.45 |
| **A47** | Purposeful step | 1.70 |
| **A50** | Clumsy jog | 2.20 |
| **A51** | Limping run | 2.40 |
| **A52** | Swerving run | 2.70 |
| **A53** | Hands-out run | 3.00 |
| **A54** | Frantic run | 3.40 |
| **A10** | Hunched run | 3.47 |
| **A55** | Sprint | 4.20 |
| **A03** | Run | 5.46 |

## Impacts

| number | name | description | who uses it in the game |
|---|---|---|---|
| **A60** | Hit in the left shoulder | The left shoulder snaps back. Revolver, pistol and automatic weapons, when the shot passes on that side. | everyone except Z01, Z08 |
| **A61** | Hit in the right shoulder | The right shoulder snaps back. Revolver, pistol and automatic weapons, when the shot passes on that side. | everyone except Z01, Z08 |
| **A62** | Hit in the chest | Takes it in the torso, folds forward and steps back. Revolver, pistol and automatic weapons. | everyone except Z01, Z08 |
| **A63** | Hit in the stomach | Doubles over and straightens up. Revolver, pistol and automatic weapons. | everyone except Z01, Z08 |
| **A64** | Hit in the face | The head snaps back. Revolver, pistol and automatic weapons. | everyone except Z01, Z08 |
| **A65** | Hit in the back | Caught from behind, it is pushed forward. | everyone except Z01, Z08 |
| **A66** | Hit in the knee | One leg gives way, then it straightens up. Revolver, pistol and automatic weapons. | everyone except Z01, Z08 |
| **A67** | Full blast | Staggers backwards. Pump shotgun, double-barrel, sniper rifle, crossbow and explosions. | everyone except Z01 |
| **A68** | Bat from the left | The whole body whips to the right. Bat and axe, if it survives. | everyone except Z01 |
| **A69** | Bat from the right | The whole body whips to the left. Bat and axe, if it survives. | everyone except Z01 |
| **A70** | Loses the left arm | The arm comes off and the body spins around. | everyone except Z01 |
| **A71** | Loses the right arm | The arm comes off and the body spins around. | everyone except Z01 |
| **A72** | Loses the left leg | Falls to the ground; from then on it crawls. | everyone except Z01 |
| **A73** | Loses the right leg | Falls to the ground; from then on it crawls. | everyone except Z01 |
| **A74** | Headless death | The headless body stands for a moment, then collapses. | everyone |
| **A75** | Death by blast | Thrown backwards. Pump shotgun, double-barrel, sniper rifle, crossbow and explosions. | everyone |
| **A76** | Death by bat | Flies off and crashes to the ground. | everyone |
| **A77** | Death by axe | Stands motionless, then slumps. | everyone |
| **A78** | Headless death, second | The headless body takes a few more blind steps, then falls. | everyone |
| **A79** | Death by blast, second | Loses its footing and ends up on its back, legs in the air. | everyone |
| **A80** | Death by bat, second | Spins around with arms wide and collapses on its side. | everyone |
| **A81** | Death by bat, third | Bent forward by the blow, falls on its face. | everyone |

## Personal animations

| code | character | name | description |
|---|---|---|---|
| **Z01.A31** | CEO | Boss walk | Wide, slow, heavy steps, with rolling shoulders. |
| **Z01.A32** | CEO | You're fired | Stops, raises the right arm and points at a player. It takes effect at 40%: for 7 seconds the horde hunts only them. |
| **Z01.A33** | CEO | Rage | Beats his chest and roars at the ceiling. Happens once, at half health: from then on he is faster. |
| **Z02.A31** | Director | Stiff march | Jerky, stiff march, arms straight along the sides. |
| **Z02.A32** | Director | Call | Raises both arms above her head and screams. At 40%, everyone within 8 metres of her starts running. |
| **Z03.A31** | Manager | Swaying gait | Rocks heavily from side to side, with the arms held away from the body. |
| **Z03.A32** | Manager | Acid vomit | Arches back, then bends forward and vomits. The pool of acid appears halfway through. |
| **Z04.A31** | Junior Developer | Ragged run | Runs fast and untidily, leaning forward, arms loose. |
| **Z04.A32** | Junior Developer | Jump over the obstacle | Takes off, clears the desk and lands on the other side. |
| **Z05.A31** | Developer | Hunched step | Walks hunched, neck forward, forearms raised and fingers moving as if on a keyboard. |
| **Z05.A32** | Developer | Sabotage | Crouches and frantically tears at the trap's wires with both hands. By the end the trap is out of order. |
| **Z06.A32** | Accountant | Grab | Throws her arms forward and clutches whoever is in front. She grabs at 60% of the movement. |
| **Z06.A33** | Accountant | Hold | Holds the victim in her arms, in front of the chest, and shakes them. Lasts up to 4 seconds, or until somebody shoots her. |
| **Z08.A31** | Janitor | Gorilla step | Heavy, shoulders hunched and arms bent, like a gorilla. |
| **Z08.A32** | Janitor | Furniture throw | Picks up furniture from the floor, lifts it above his head and hurls it with both hands. It leaves at 62%. |
| **Z09.A31** | Cleaner | Shuffling step | Drags her feet, right hand low as if carrying a bucket. |
| **Z09.A32** | Cleaner | Bucket splash | Throws the water forward with a wide sweep of both arms. The puddle appears halfway through. |
| **Z10.A31** | Security Guard | Dazed step | Staggers, right arm stiff along the side with the pistol in hand, head lolling. |
| **Z10.A32** | Security Guard | Random shots | Sways and fires up to three shots in random directions, the arm jerking at every shot. |
| **Z10.A33** | Security Guard | Empty weapon | Shakes the empty pistol, looks at it, then angrily drops the arm and throws it away. |

## Full list of codes

**Z01 CEO**: Z01.A01 Idle, Z01.A02 Walk, Z01.A03 Run, Z01.A04 Basic hit, Z01.A05 Stunned, Z01.A06 Death: slow collapse, Z01.A07 Limping walk, Z01.A08 Arms-out walk, Z01.A09 Swerving walk, Z01.A10 Hunched run, Z01.A11 Crawl, Z01.A12 Swipe, Z01.A13 Bite, Z01.A14 Fists on the door, Z01.A15 Scratches, Z01.A16 Shoulder to the door, Z01.A17 Fists on tall furniture, Z01.A18 Shoulder charge, Z01.A19 Shove, Z01.A20 Fists on low furniture, Z01.A21 Reach over the obstacle, Z01.A22 Kick, Z01.A23 Trip, Z01.A24 Trip and fall, Z01.A25 Electrocuted, Z01.A26 Knocked down, Z01.A27 Death: backwards, Z01.A28 Death: legs give way, Z01.A29 Death: spin, Z01.A40 Dragging walk, Z01.A41 Crumpled walk, Z01.A42 Stiff walk, Z01.A43 Hunchback walk, Z01.A44 Jerky walk, Z01.A45 Stumbling walk, Z01.A46 Predator step, Z01.A47 Purposeful step, Z01.A48 On all fours, Z01.A50 Clumsy jog, Z01.A51 Limping run, Z01.A52 Swerving run, Z01.A53 Hands-out run, Z01.A54 Frantic run, Z01.A55 Sprint, Z01.A31 Boss walk, Z01.A32 You're fired, Z01.A33 Rage, Z01.A60 Hit in the left shoulder, Z01.A61 Hit in the right shoulder, Z01.A62 Hit in the chest, Z01.A63 Hit in the stomach, Z01.A64 Hit in the face, Z01.A65 Hit in the back, Z01.A66 Hit in the knee, Z01.A67 Full blast, Z01.A68 Bat from the left, Z01.A69 Bat from the right, Z01.A70 Loses the left arm, Z01.A71 Loses the right arm, Z01.A72 Loses the left leg, Z01.A73 Loses the right leg, Z01.A74 Headless death, Z01.A75 Death by blast, Z01.A76 Death by bat, Z01.A77 Death by axe, Z01.A78 Headless death, second, Z01.A79 Death by blast, second, Z01.A80 Death by bat, second, Z01.A81 Death by bat, third

**Z02 Director**: Z02.A01 Idle, Z02.A02 Walk, Z02.A03 Run, Z02.A04 Basic hit, Z02.A05 Stunned, Z02.A06 Death: slow collapse, Z02.A07 Limping walk, Z02.A08 Arms-out walk, Z02.A09 Swerving walk, Z02.A10 Hunched run, Z02.A11 Crawl, Z02.A12 Swipe, Z02.A13 Bite, Z02.A14 Fists on the door, Z02.A15 Scratches, Z02.A16 Shoulder to the door, Z02.A17 Fists on tall furniture, Z02.A18 Shoulder charge, Z02.A19 Shove, Z02.A20 Fists on low furniture, Z02.A21 Reach over the obstacle, Z02.A22 Kick, Z02.A23 Trip, Z02.A24 Trip and fall, Z02.A25 Electrocuted, Z02.A26 Knocked down, Z02.A27 Death: backwards, Z02.A28 Death: legs give way, Z02.A29 Death: spin, Z02.A40 Dragging walk, Z02.A41 Crumpled walk, Z02.A42 Stiff walk, Z02.A43 Hunchback walk, Z02.A44 Jerky walk, Z02.A45 Stumbling walk, Z02.A46 Predator step, Z02.A47 Purposeful step, Z02.A48 On all fours, Z02.A50 Clumsy jog, Z02.A51 Limping run, Z02.A52 Swerving run, Z02.A53 Hands-out run, Z02.A54 Frantic run, Z02.A55 Sprint, Z02.A31 Stiff march, Z02.A32 Call, Z02.A60 Hit in the left shoulder, Z02.A61 Hit in the right shoulder, Z02.A62 Hit in the chest, Z02.A63 Hit in the stomach, Z02.A64 Hit in the face, Z02.A65 Hit in the back, Z02.A66 Hit in the knee, Z02.A67 Full blast, Z02.A68 Bat from the left, Z02.A69 Bat from the right, Z02.A70 Loses the left arm, Z02.A71 Loses the right arm, Z02.A72 Loses the left leg, Z02.A73 Loses the right leg, Z02.A74 Headless death, Z02.A75 Death by blast, Z02.A76 Death by bat, Z02.A77 Death by axe, Z02.A78 Headless death, second, Z02.A79 Death by blast, second, Z02.A80 Death by bat, second, Z02.A81 Death by bat, third

**Z03 Manager**: Z03.A01 Idle, Z03.A02 Walk, Z03.A03 Run, Z03.A04 Basic hit, Z03.A05 Stunned, Z03.A06 Death: slow collapse, Z03.A07 Limping walk, Z03.A08 Arms-out walk, Z03.A09 Swerving walk, Z03.A10 Hunched run, Z03.A11 Crawl, Z03.A12 Swipe, Z03.A13 Bite, Z03.A14 Fists on the door, Z03.A15 Scratches, Z03.A16 Shoulder to the door, Z03.A17 Fists on tall furniture, Z03.A18 Shoulder charge, Z03.A19 Shove, Z03.A20 Fists on low furniture, Z03.A21 Reach over the obstacle, Z03.A22 Kick, Z03.A23 Trip, Z03.A24 Trip and fall, Z03.A25 Electrocuted, Z03.A26 Knocked down, Z03.A27 Death: backwards, Z03.A28 Death: legs give way, Z03.A29 Death: spin, Z03.A40 Dragging walk, Z03.A41 Crumpled walk, Z03.A42 Stiff walk, Z03.A43 Hunchback walk, Z03.A44 Jerky walk, Z03.A45 Stumbling walk, Z03.A46 Predator step, Z03.A47 Purposeful step, Z03.A48 On all fours, Z03.A50 Clumsy jog, Z03.A51 Limping run, Z03.A52 Swerving run, Z03.A53 Hands-out run, Z03.A54 Frantic run, Z03.A55 Sprint, Z03.A31 Swaying gait, Z03.A32 Acid vomit, Z03.A60 Hit in the left shoulder, Z03.A61 Hit in the right shoulder, Z03.A62 Hit in the chest, Z03.A63 Hit in the stomach, Z03.A64 Hit in the face, Z03.A65 Hit in the back, Z03.A66 Hit in the knee, Z03.A67 Full blast, Z03.A68 Bat from the left, Z03.A69 Bat from the right, Z03.A70 Loses the left arm, Z03.A71 Loses the right arm, Z03.A72 Loses the left leg, Z03.A73 Loses the right leg, Z03.A74 Headless death, Z03.A75 Death by blast, Z03.A76 Death by bat, Z03.A77 Death by axe, Z03.A78 Headless death, second, Z03.A79 Death by blast, second, Z03.A80 Death by bat, second, Z03.A81 Death by bat, third

**Z04 Junior Developer**: Z04.A01 Idle, Z04.A02 Walk, Z04.A03 Run, Z04.A04 Basic hit, Z04.A05 Stunned, Z04.A06 Death: slow collapse, Z04.A07 Limping walk, Z04.A08 Arms-out walk, Z04.A09 Swerving walk, Z04.A10 Hunched run, Z04.A11 Crawl, Z04.A12 Swipe, Z04.A13 Bite, Z04.A14 Fists on the door, Z04.A15 Scratches, Z04.A16 Shoulder to the door, Z04.A17 Fists on tall furniture, Z04.A18 Shoulder charge, Z04.A19 Shove, Z04.A20 Fists on low furniture, Z04.A21 Reach over the obstacle, Z04.A22 Kick, Z04.A23 Trip, Z04.A24 Trip and fall, Z04.A25 Electrocuted, Z04.A26 Knocked down, Z04.A27 Death: backwards, Z04.A28 Death: legs give way, Z04.A29 Death: spin, Z04.A40 Dragging walk, Z04.A41 Crumpled walk, Z04.A42 Stiff walk, Z04.A43 Hunchback walk, Z04.A44 Jerky walk, Z04.A45 Stumbling walk, Z04.A46 Predator step, Z04.A47 Purposeful step, Z04.A48 On all fours, Z04.A50 Clumsy jog, Z04.A51 Limping run, Z04.A52 Swerving run, Z04.A53 Hands-out run, Z04.A54 Frantic run, Z04.A55 Sprint, Z04.A31 Ragged run, Z04.A32 Jump over the obstacle, Z04.A60 Hit in the left shoulder, Z04.A61 Hit in the right shoulder, Z04.A62 Hit in the chest, Z04.A63 Hit in the stomach, Z04.A64 Hit in the face, Z04.A65 Hit in the back, Z04.A66 Hit in the knee, Z04.A67 Full blast, Z04.A68 Bat from the left, Z04.A69 Bat from the right, Z04.A70 Loses the left arm, Z04.A71 Loses the right arm, Z04.A72 Loses the left leg, Z04.A73 Loses the right leg, Z04.A74 Headless death, Z04.A75 Death by blast, Z04.A76 Death by bat, Z04.A77 Death by axe, Z04.A78 Headless death, second, Z04.A79 Death by blast, second, Z04.A80 Death by bat, second, Z04.A81 Death by bat, third

**Z05 Developer**: Z05.A01 Idle, Z05.A02 Walk, Z05.A03 Run, Z05.A04 Basic hit, Z05.A05 Stunned, Z05.A06 Death: slow collapse, Z05.A07 Limping walk, Z05.A08 Arms-out walk, Z05.A09 Swerving walk, Z05.A10 Hunched run, Z05.A11 Crawl, Z05.A12 Swipe, Z05.A13 Bite, Z05.A14 Fists on the door, Z05.A15 Scratches, Z05.A16 Shoulder to the door, Z05.A17 Fists on tall furniture, Z05.A18 Shoulder charge, Z05.A19 Shove, Z05.A20 Fists on low furniture, Z05.A21 Reach over the obstacle, Z05.A22 Kick, Z05.A23 Trip, Z05.A24 Trip and fall, Z05.A25 Electrocuted, Z05.A26 Knocked down, Z05.A27 Death: backwards, Z05.A28 Death: legs give way, Z05.A29 Death: spin, Z05.A40 Dragging walk, Z05.A41 Crumpled walk, Z05.A42 Stiff walk, Z05.A43 Hunchback walk, Z05.A44 Jerky walk, Z05.A45 Stumbling walk, Z05.A46 Predator step, Z05.A47 Purposeful step, Z05.A48 On all fours, Z05.A50 Clumsy jog, Z05.A51 Limping run, Z05.A52 Swerving run, Z05.A53 Hands-out run, Z05.A54 Frantic run, Z05.A55 Sprint, Z05.A31 Hunched step, Z05.A32 Sabotage, Z05.A60 Hit in the left shoulder, Z05.A61 Hit in the right shoulder, Z05.A62 Hit in the chest, Z05.A63 Hit in the stomach, Z05.A64 Hit in the face, Z05.A65 Hit in the back, Z05.A66 Hit in the knee, Z05.A67 Full blast, Z05.A68 Bat from the left, Z05.A69 Bat from the right, Z05.A70 Loses the left arm, Z05.A71 Loses the right arm, Z05.A72 Loses the left leg, Z05.A73 Loses the right leg, Z05.A74 Headless death, Z05.A75 Death by blast, Z05.A76 Death by bat, Z05.A77 Death by axe, Z05.A78 Headless death, second, Z05.A79 Death by blast, second, Z05.A80 Death by bat, second, Z05.A81 Death by bat, third

**Z06 Accountant**: Z06.A01 Idle, Z06.A02 Walk, Z06.A03 Run, Z06.A04 Basic hit, Z06.A05 Stunned, Z06.A06 Death: slow collapse, Z06.A07 Limping walk, Z06.A08 Arms-out walk, Z06.A09 Swerving walk, Z06.A10 Hunched run, Z06.A11 Crawl, Z06.A12 Swipe, Z06.A13 Bite, Z06.A14 Fists on the door, Z06.A15 Scratches, Z06.A16 Shoulder to the door, Z06.A17 Fists on tall furniture, Z06.A18 Shoulder charge, Z06.A19 Shove, Z06.A20 Fists on low furniture, Z06.A21 Reach over the obstacle, Z06.A22 Kick, Z06.A23 Trip, Z06.A24 Trip and fall, Z06.A25 Electrocuted, Z06.A26 Knocked down, Z06.A27 Death: backwards, Z06.A28 Death: legs give way, Z06.A29 Death: spin, Z06.A40 Dragging walk, Z06.A41 Crumpled walk, Z06.A42 Stiff walk, Z06.A43 Hunchback walk, Z06.A44 Jerky walk, Z06.A45 Stumbling walk, Z06.A46 Predator step, Z06.A47 Purposeful step, Z06.A48 On all fours, Z06.A50 Clumsy jog, Z06.A51 Limping run, Z06.A52 Swerving run, Z06.A53 Hands-out run, Z06.A54 Frantic run, Z06.A55 Sprint, Z06.A32 Grab, Z06.A33 Hold, Z06.A60 Hit in the left shoulder, Z06.A61 Hit in the right shoulder, Z06.A62 Hit in the chest, Z06.A63 Hit in the stomach, Z06.A64 Hit in the face, Z06.A65 Hit in the back, Z06.A66 Hit in the knee, Z06.A67 Full blast, Z06.A68 Bat from the left, Z06.A69 Bat from the right, Z06.A70 Loses the left arm, Z06.A71 Loses the right arm, Z06.A72 Loses the left leg, Z06.A73 Loses the right leg, Z06.A74 Headless death, Z06.A75 Death by blast, Z06.A76 Death by bat, Z06.A77 Death by axe, Z06.A78 Headless death, second, Z06.A79 Death by blast, second, Z06.A80 Death by bat, second, Z06.A81 Death by bat, third

**Z07 Clerk**: Z07.A01 Idle, Z07.A02 Walk, Z07.A03 Run, Z07.A04 Basic hit, Z07.A05 Stunned, Z07.A06 Death: slow collapse, Z07.A07 Limping walk, Z07.A08 Arms-out walk, Z07.A09 Swerving walk, Z07.A10 Hunched run, Z07.A11 Crawl, Z07.A12 Swipe, Z07.A13 Bite, Z07.A14 Fists on the door, Z07.A15 Scratches, Z07.A16 Shoulder to the door, Z07.A17 Fists on tall furniture, Z07.A18 Shoulder charge, Z07.A19 Shove, Z07.A20 Fists on low furniture, Z07.A21 Reach over the obstacle, Z07.A22 Kick, Z07.A23 Trip, Z07.A24 Trip and fall, Z07.A25 Electrocuted, Z07.A26 Knocked down, Z07.A27 Death: backwards, Z07.A28 Death: legs give way, Z07.A29 Death: spin, Z07.A40 Dragging walk, Z07.A41 Crumpled walk, Z07.A42 Stiff walk, Z07.A43 Hunchback walk, Z07.A44 Jerky walk, Z07.A45 Stumbling walk, Z07.A46 Predator step, Z07.A47 Purposeful step, Z07.A48 On all fours, Z07.A50 Clumsy jog, Z07.A51 Limping run, Z07.A52 Swerving run, Z07.A53 Hands-out run, Z07.A54 Frantic run, Z07.A55 Sprint, Z07.A60 Hit in the left shoulder, Z07.A61 Hit in the right shoulder, Z07.A62 Hit in the chest, Z07.A63 Hit in the stomach, Z07.A64 Hit in the face, Z07.A65 Hit in the back, Z07.A66 Hit in the knee, Z07.A67 Full blast, Z07.A68 Bat from the left, Z07.A69 Bat from the right, Z07.A70 Loses the left arm, Z07.A71 Loses the right arm, Z07.A72 Loses the left leg, Z07.A73 Loses the right leg, Z07.A74 Headless death, Z07.A75 Death by blast, Z07.A76 Death by bat, Z07.A77 Death by axe, Z07.A78 Headless death, second, Z07.A79 Death by blast, second, Z07.A80 Death by bat, second, Z07.A81 Death by bat, third

**Z08 Janitor**: Z08.A01 Idle, Z08.A02 Walk, Z08.A03 Run, Z08.A04 Basic hit, Z08.A05 Stunned, Z08.A06 Death: slow collapse, Z08.A07 Limping walk, Z08.A08 Arms-out walk, Z08.A09 Swerving walk, Z08.A10 Hunched run, Z08.A11 Crawl, Z08.A12 Swipe, Z08.A13 Bite, Z08.A14 Fists on the door, Z08.A15 Scratches, Z08.A16 Shoulder to the door, Z08.A17 Fists on tall furniture, Z08.A18 Shoulder charge, Z08.A19 Shove, Z08.A20 Fists on low furniture, Z08.A21 Reach over the obstacle, Z08.A22 Kick, Z08.A23 Trip, Z08.A24 Trip and fall, Z08.A25 Electrocuted, Z08.A26 Knocked down, Z08.A27 Death: backwards, Z08.A28 Death: legs give way, Z08.A29 Death: spin, Z08.A40 Dragging walk, Z08.A41 Crumpled walk, Z08.A42 Stiff walk, Z08.A43 Hunchback walk, Z08.A44 Jerky walk, Z08.A45 Stumbling walk, Z08.A46 Predator step, Z08.A47 Purposeful step, Z08.A48 On all fours, Z08.A50 Clumsy jog, Z08.A51 Limping run, Z08.A52 Swerving run, Z08.A53 Hands-out run, Z08.A54 Frantic run, Z08.A55 Sprint, Z08.A31 Gorilla step, Z08.A32 Furniture throw, Z08.A60 Hit in the left shoulder, Z08.A61 Hit in the right shoulder, Z08.A62 Hit in the chest, Z08.A63 Hit in the stomach, Z08.A64 Hit in the face, Z08.A65 Hit in the back, Z08.A66 Hit in the knee, Z08.A67 Full blast, Z08.A68 Bat from the left, Z08.A69 Bat from the right, Z08.A70 Loses the left arm, Z08.A71 Loses the right arm, Z08.A72 Loses the left leg, Z08.A73 Loses the right leg, Z08.A74 Headless death, Z08.A75 Death by blast, Z08.A76 Death by bat, Z08.A77 Death by axe, Z08.A78 Headless death, second, Z08.A79 Death by blast, second, Z08.A80 Death by bat, second, Z08.A81 Death by bat, third

**Z09 Cleaner**: Z09.A01 Idle, Z09.A02 Walk, Z09.A03 Run, Z09.A04 Basic hit, Z09.A05 Stunned, Z09.A06 Death: slow collapse, Z09.A07 Limping walk, Z09.A08 Arms-out walk, Z09.A09 Swerving walk, Z09.A10 Hunched run, Z09.A11 Crawl, Z09.A12 Swipe, Z09.A13 Bite, Z09.A14 Fists on the door, Z09.A15 Scratches, Z09.A16 Shoulder to the door, Z09.A17 Fists on tall furniture, Z09.A18 Shoulder charge, Z09.A19 Shove, Z09.A20 Fists on low furniture, Z09.A21 Reach over the obstacle, Z09.A22 Kick, Z09.A23 Trip, Z09.A24 Trip and fall, Z09.A25 Electrocuted, Z09.A26 Knocked down, Z09.A27 Death: backwards, Z09.A28 Death: legs give way, Z09.A29 Death: spin, Z09.A40 Dragging walk, Z09.A41 Crumpled walk, Z09.A42 Stiff walk, Z09.A43 Hunchback walk, Z09.A44 Jerky walk, Z09.A45 Stumbling walk, Z09.A46 Predator step, Z09.A47 Purposeful step, Z09.A48 On all fours, Z09.A50 Clumsy jog, Z09.A51 Limping run, Z09.A52 Swerving run, Z09.A53 Hands-out run, Z09.A54 Frantic run, Z09.A55 Sprint, Z09.A31 Shuffling step, Z09.A32 Bucket splash, Z09.A60 Hit in the left shoulder, Z09.A61 Hit in the right shoulder, Z09.A62 Hit in the chest, Z09.A63 Hit in the stomach, Z09.A64 Hit in the face, Z09.A65 Hit in the back, Z09.A66 Hit in the knee, Z09.A67 Full blast, Z09.A68 Bat from the left, Z09.A69 Bat from the right, Z09.A70 Loses the left arm, Z09.A71 Loses the right arm, Z09.A72 Loses the left leg, Z09.A73 Loses the right leg, Z09.A74 Headless death, Z09.A75 Death by blast, Z09.A76 Death by bat, Z09.A77 Death by axe, Z09.A78 Headless death, second, Z09.A79 Death by blast, second, Z09.A80 Death by bat, second, Z09.A81 Death by bat, third

**Z10 Security Guard**: Z10.A01 Idle, Z10.A02 Walk, Z10.A03 Run, Z10.A04 Basic hit, Z10.A05 Stunned, Z10.A06 Death: slow collapse, Z10.A07 Limping walk, Z10.A08 Arms-out walk, Z10.A09 Swerving walk, Z10.A10 Hunched run, Z10.A11 Crawl, Z10.A12 Swipe, Z10.A13 Bite, Z10.A14 Fists on the door, Z10.A15 Scratches, Z10.A16 Shoulder to the door, Z10.A17 Fists on tall furniture, Z10.A18 Shoulder charge, Z10.A19 Shove, Z10.A20 Fists on low furniture, Z10.A21 Reach over the obstacle, Z10.A22 Kick, Z10.A23 Trip, Z10.A24 Trip and fall, Z10.A25 Electrocuted, Z10.A26 Knocked down, Z10.A27 Death: backwards, Z10.A28 Death: legs give way, Z10.A29 Death: spin, Z10.A40 Dragging walk, Z10.A41 Crumpled walk, Z10.A42 Stiff walk, Z10.A43 Hunchback walk, Z10.A44 Jerky walk, Z10.A45 Stumbling walk, Z10.A46 Predator step, Z10.A47 Purposeful step, Z10.A48 On all fours, Z10.A50 Clumsy jog, Z10.A51 Limping run, Z10.A52 Swerving run, Z10.A53 Hands-out run, Z10.A54 Frantic run, Z10.A55 Sprint, Z10.A31 Dazed step, Z10.A32 Random shots, Z10.A33 Empty weapon, Z10.A60 Hit in the left shoulder, Z10.A61 Hit in the right shoulder, Z10.A62 Hit in the chest, Z10.A63 Hit in the stomach, Z10.A64 Hit in the face, Z10.A65 Hit in the back, Z10.A66 Hit in the knee, Z10.A67 Full blast, Z10.A68 Bat from the left, Z10.A69 Bat from the right, Z10.A70 Loses the left arm, Z10.A71 Loses the right arm, Z10.A72 Loses the left leg, Z10.A73 Loses the right leg, Z10.A74 Headless death, Z10.A75 Death by blast, Z10.A76 Death by bat, Z10.A77 Death by axe, Z10.A78 Headless death, second, Z10.A79 Death by blast, second, Z10.A80 Death by bat, second, Z10.A81 Death by bat, third
