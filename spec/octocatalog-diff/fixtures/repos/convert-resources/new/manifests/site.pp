node default {
  if $facts['test_class'] {
    include "test::${facts['test_class']}"
  } else {
    include test
  }
}
