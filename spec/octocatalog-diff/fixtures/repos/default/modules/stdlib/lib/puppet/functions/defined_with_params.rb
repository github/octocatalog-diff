Puppet::Functions.create_function(:defined_with_params) do
  def defined_with_params(reference, params = {})
    params = {} if params.nil? || params == ''
    scope = closure_scope
    resource = scope.findresource(reference.to_s)
    return false unless resource

    matches = params.map { |key, value| resource[key] == value }
    params.empty? || !matches.include?(false)
  end
end
