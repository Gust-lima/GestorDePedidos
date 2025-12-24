from flask import Flask, request, jsonify
from flask_sqlalchemy import SQLAlchemy

app = Flask(__name__)
app.config['SQLALCHEMY_DATABASE_URI'] = 'sqlite:///gestor_pedidos.db'
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False
db = SQLAlchemy(app)

class Product(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(80), unique=True, nullable=False)
    price = db.Column(db.Float, nullable=False)

    def __repr__(self):
        return f'<Product {self.name}>'

class Client(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(80), nullable=False)
    phone = db.Column(db.String(20), nullable=True) # Para entrega
    address = db.Column(db.String(120), nullable=True) # Para entrega

    def __repr__(self):
        return f'<Client {self.name}>'

class Order(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    client_id = db.Column(db.Integer, db.ForeignKey('client.id'), nullable=False)
    client = db.relationship('Client', backref=db.backref('orders', lazy=True))
    order_type = db.Column(db.String(20), nullable=False) # 'retirada' ou 'entrega'
    payment_method = db.Column(db.String(50), nullable=False)
    total_price = db.Column(db.Float, nullable=False)
    status = db.Column(db.String(20), nullable=False, default='pending') # pending, preparing, ready, delivered, cancelled
    created_at = db.Column(db.DateTime, default=db.func.now())

    def __repr__(self):
        return f'<Order {self.id}>'

class OrderItem(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    order_id = db.Column(db.Integer, db.ForeignKey('order.id'), nullable=False)
    product_id = db.Column(db.Integer, db.ForeignKey('product.id'), nullable=False)
    quantity = db.Column(db.Integer, nullable=False)
    product = db.relationship('Product')

    def __repr__(self):
        return f'<OrderItem {self.id}>'

@app.route('/orders', methods=['POST'])
def create_order():
    data = request.get_json()
    client_id = data['client_id']
    order_type = data['order_type']
    payment_method = data['payment_method']
    items = data['items']

    total_price = 0
    for item in items:
        product = Product.query.get(item['product_id'])
        if not product:
            return jsonify({'message': f'Product with ID {item['product_id']} not found'}), 404
        total_price += product.price * item['quantity']

    new_order = Order(client_id=client_id, order_type=order_type, payment_method=payment_method, total_price=total_price)
    db.session.add(new_order)
    db.session.commit()

    for item in items:
        order_item = OrderItem(order_id=new_order.id, product_id=item['product_id'], quantity=item['quantity'])
        db.session.add(order_item)
    db.session.commit()

    return jsonify({'message': 'Order created successfully!', 'order_id': new_order.id}), 201

@app.route('/orders', methods=['GET'])
def get_orders():
    orders = Order.query.all()
    orders_data = []
    for order in orders:
        client = Client.query.get(order.client_id)
        items = OrderItem.query.filter_by(order_id=order.id).all()
        items_data = []
        for item in items:
            product = Product.query.get(item.product_id)
            items_data.append({'product_name': product.name, 'quantity': item.quantity, 'price': product.price})
        orders_data.append({
            'id': order.id,
            'client_name': client.name,
            'order_type': order.order_type,
            'payment_method': order.payment_method,
            'total_price': order.total_price,
            'status': order.status,
            'created_at': order.created_at.isoformat(),
            'items': items_data
        })
    return jsonify(orders_data)

@app.route('/orders/<int:order_id>/status', methods=['PUT'])
def update_order_status(order_id):
    order = Order.query.get_or_404(order_id)
    data = request.get_json()
    new_status = data.get('status')
    if new_status in ['pending', 'preparing', 'ready', 'delivered', 'cancelled']:
        order.status = new_status
        db.session.commit()
        return jsonify({'message': f'Order {order_id} status updated to {new_status}!'}), 200
    return jsonify({'message': 'Invalid status provided.'}), 400

@app.route('/')
def hello_world():
    return 'Hello, World!'

@app.route('/products', methods=['GET'])
def get_products():
    products = Product.query.all()
    return jsonify([{'id': product.id, 'name': product.name, 'price': product.price} for product in products])

@app.route('/products', methods=['POST'])
def add_product():
    data = request.get_json()
    new_product = Product(name=data['name'], price=data['price'])
    db.session.add(new_product)
    db.session.commit()
    return jsonify({'message': 'Product added successfully!'}), 201

@app.route('/products/<int:product_id>', methods=['DELETE'])
def delete_product(product_id):
    product = Product.query.get_or_404(product_id)
    db.session.delete(product)
    db.session.commit()
    return jsonify({'message': 'Product deleted successfully!'}), 200

@app.route('/products/<int:product_id>', methods=['PUT'])
def update_product(product_id):
    product = Product.query.get_or_404(product_id)
    data = request.get_json()
    product.name = data.get('name', product.name)
    product.price = data.get('price', product.price)
    db.session.commit()
    return jsonify({'message': 'Product updated successfully!'}), 200

@app.route('/clients', methods=['GET'])
def get_clients():
    clients = Client.query.all()
    return jsonify([{'id': client.id, 'name': client.name, 'phone': client.phone, 'address': client.address} for client in clients])

@app.route('/clients', methods=['POST'])
def add_client():
    data = request.get_json()
    new_client = Client(name=data['name'], phone=data.get('phone'), address=data.get('address'))
    db.session.add(new_client)
    db.session.commit()
    return jsonify({'message': 'Client added successfully!'}), 201

@app.route('/clients/<int:client_id>', methods=['PUT'])
def update_client(client_id):
    client = Client.query.get_or_404(client_id)
    data = request.get_json()
    client.name = data.get('name', client.name)
    client.phone = data.get('phone', client.phone)
    client.address = data.get('address', client.address)
    db.session.commit()
    return jsonify({'message': 'Client updated successfully!'}), 200

@app.route('/clients/<int:client_id>', methods=['DELETE'])
def delete_client(client_id):
    client = Client.query.get_or_404(client_id)
    db.session.delete(client)
    db.session.commit()
    return jsonify({'message': 'Client deleted successfully!'}), 200

@app.route('/orders/<int:order_id>', methods=['DELETE'])
def delete_order(order_id):
    order = Order.query.get_or_404(order_id)
    OrderItem.query.filter_by(order_id=order.id).delete()
    db.session.delete(order)
    db.session.commit()
    return jsonify({'message': 'Order deleted successfully!'}), 200

@app.route('/orders/<int:order_id>', methods=['GET'])
def get_order(order_id):
    order = Order.query.get_or_404(order_id)
    client = Client.query.get(order.client_id)
    items = OrderItem.query.filter_by(order_id=order.id).all()
    items_data = []
    for item in items:
        product = Product.query.get(item.product_id)
        items_data.append({'product_name': product.name, 'quantity': item.quantity, 'price': product.price})
    order_data = {
        'id': order.id,
        'client_name': client.name,
        'order_type': order.order_type,
        'payment_method': order.payment_method,
        'total_price': order.total_price,
        'status': order.status,
        'created_at': order.created_at.isoformat(),
        'items': items_data
    }
    return jsonify(order_data), 200

if __name__ == '__main__':
    with app.app_context():
        db.create_all()
    app.run(debug=True, host='0.0.0.0')
