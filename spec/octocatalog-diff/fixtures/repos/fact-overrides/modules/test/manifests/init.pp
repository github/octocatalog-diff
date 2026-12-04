class test {
  file { '/tmp/ipaddress':
    content => $facts['ipaddress'],
  }

  if $facts['foofoo'] {
    file { '/tmp/foofoo':
      content => $facts['foofoo'],
    }
  }
}
