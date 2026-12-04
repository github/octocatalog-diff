Puppet::Functions.create_function(:ensure_resource) do
  def ensure_resource(type, title, params = {})
    params ||= {}
    [title].flatten.each do |item|
      next if call_function('defined_with_params', "#{type}[#{item}]", params)

      call_function('create_resources', type.capitalize, { item => params })
    end
  end
end
