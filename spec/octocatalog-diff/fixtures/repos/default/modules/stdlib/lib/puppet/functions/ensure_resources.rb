Puppet::Functions.create_function(:ensure_resources) do
  def ensure_resources(type, title, params = {})
    params ||= {}
    raise ArgumentError, 'ensure_resources(): Requires second argument to be a Hash' unless title.is_a?(Hash)

    title.each do |resource_name, resource_params|
      merged = resource_params ? params.merge(resource_params) : params
      call_function('ensure_resource', type, resource_name, merged)
    end
  end
end
