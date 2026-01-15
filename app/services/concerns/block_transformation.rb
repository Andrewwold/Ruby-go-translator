# Block Transformation concern for handling Ruby blocks
module BlockTransformation
  extend ActiveSupport::Concern

  private

  def extract_block_variable(args)
    if args && args.children && args.children[0] && args.children[0].children
      args.children[0].children[0].to_s
    else
      "item"
    end
  end

  def process_block_transform(node, send_node, args, body, transform_type)
    array = process_node_to_string(send_node.children[0])
    var_name = extract_block_variable(args)
    
    case transform_type
    when "map"
      process_map_transform(array, var_name, body)
    when "filter"
      process_filter_transform(array, var_name, body)
    when "reject"
      process_reject_transform(array, var_name, body)
    else
      raise NotImplementedError, "Unknown transform type: #{transform_type}"
    end
  end

  def process_map_transform(array, var_name, body)
    raise NotImplementedError, "Subclass must implement process_map_transform"
  end

  def process_filter_transform(array, var_name, body)
    raise NotImplementedError, "Subclass must implement process_filter_transform"
  end

  def process_reject_transform(array, var_name, body)
    raise NotImplementedError, "Subclass must implement process_reject_transform"
  end
end
