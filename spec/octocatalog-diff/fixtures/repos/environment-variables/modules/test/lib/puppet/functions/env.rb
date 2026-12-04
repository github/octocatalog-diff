Puppet::Functions.create_function(:env) do
  dispatch :env do
    param 'String', :var_name
  end

  def env(var_name)
    ENV[var_name]
  end
end
