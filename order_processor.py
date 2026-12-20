import json
def lambda_handler(event, context):
    print("Order received:", event)
    return {
        'statusCode': 200,
        'body': json.dumps({'message': 'Order Processed!'})
    }