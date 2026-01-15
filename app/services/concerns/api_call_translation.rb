# API Call Translation concern for handling HTTP/API calls
module ApiCallTranslation
  extend ActiveSupport::Concern

  private

  def is_api_call?(receiver, method_name)
    return false if receiver.nil?
    
    http_methods = [:get, :post, :put, :delete, :patch, :head, :options]
    return true if http_methods.include?(method_name)
    
    if receiver.type == :const
      const_name = receiver.children[0].to_s
      http_clients = ['RestClient', 'HTTParty', 'Net', 'HTTP']
      return true if http_clients.any? { |client| const_name.include?(client) }
    end
    
    false
  end

  def extract_api_options(options_node)
    return { headers: {}, body: nil, params: nil } if options_node.nil? || options_node.type != :hash
    
    headers_pairs = []
    body_value = nil
    params_value = nil
    
    options_node.children.each_slice(2) do |key_node, value_node|
      key = process_node_to_string(key_node)
      if key.include?("header") || key.include?("Header")
        headers_pairs << { key: key, value: process_node_to_string(value_node) }
      elsif key.include?("body") || key.include?("Body")
        body_value = process_node_to_string(value_node)
      elsif key.include?("params") || key.include?("Params")
        params_value = process_node_to_string(value_node)
      end
    end
    
    {
      headers: headers_pairs,
      body: body_value,
      params: params_value
    }
  end
end
