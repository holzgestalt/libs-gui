#import "Testing.h"
#import "../../../Source/GSCassowarySolver.h"

static double
valueOf(GSCassowarySolver *solver, GSCSVariable *variable)
{
  return [[[solver solve] resultForVariable: variable] doubleValue];
}

int main(void)
{
  START_SET("Cassowary conflicting required constraints")
  GSCassowarySolver *solver = AUTORELEASE([GSCassowarySolver new]);
  [solver enablePriorityLevels];
  GSCSVariable *x = [GSCSVariable variableWithValue: 0 name: @"x"];
  GSCSVariable *y = [GSCSVariable variableWithValue: 0 name: @"y"];
  GSCSConstraint *ten = [GSCSConstraint constraintWithLeftVariable: x
    operator: GSCSConstraintOperatorEqual rightConstant: 10];
  GSCSConstraint *twenty = [GSCSConstraint constraintWithLeftVariable: x
    operator: GSCSConstraintOperatorEqual rightConstant: 20];
  GSCSConstraint *same = [GSCSConstraint constraintWithLeftVariable: y
    operator: GSCSConstraintOperatorEqual rightVariable: x];
  GSCSConstraint *atMostFive = [GSCSConstraint constraintWithLeftVariable: x
    operator: GSCSConstraintOperatorLessThanOrEqual rightConstant: 5];

  [solver addConstraint: ten];
  PASS_RUNS([solver addConstraint: twenty],
    "a conflicting required constraint does not raise")
  [solver addConstraint: same];
  PASS(fabs(valueOf(solver, x) - 10) < .01 && fabs(valueOf(solver, y) - 10) < .01,
    "the conflicting constraint is left out and the others still hold")
  PASS_RUNS([solver removeConstraint: twenty],
    "a constraint that was left out can be removed")
  PASS_RUNS([solver addConstraints: [NSArray arrayWithObject: atMostFive]],
    "a conflicting inequality in a group does not raise")
  PASS(fabs(valueOf(solver, y) - 10) < .01,
    "the conflicting inequality is left out")
  [solver removeConstraint: atMostFive];
  [solver removeConstraint: ten];
  [solver addConstraint: twenty];
  PASS(fabs(valueOf(solver, x) - 20) < .01 && fabs(valueOf(solver, y) - 20) < .01,
    "a constraint left out earlier can be added once it no longer conflicts")
  END_SET("Cassowary conflicting required constraints")
  return 0;
}
