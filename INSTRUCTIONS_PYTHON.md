# Python Language Instructions

## How to Import Libraries

In Python, libraries are imported using the `import` statement. Python uses pip (package installer) for dependency management.

### Basic Import Syntax

```python
import os
import sys
import json
```

### Import with Alias

```python
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
```

### Import Specific Functions

```python
from datetime import datetime, timedelta
from flask import Flask, request, jsonify
```

### Import Everything (Not Recommended)

```python
from math import *
```

### Installing Packages

1. **Using pip**:
   ```bash
   pip install package-name
   pip install flask
   pip install django
   ```

2. **Using requirements.txt**:
   ```bash
   pip install -r requirements.txt
   ```

3. **Using pipenv** (virtual environment):
   ```bash
   pipenv install package-name
   ```

4. **Using conda**:
   ```bash
   conda install package-name
   ```

### Virtual Environments

```bash
# Create virtual environment
python -m venv venv

# Activate (Windows)
venv\Scripts\activate

# Activate (Mac/Linux)
source venv/bin/activate

# Install packages
pip install package-name
```

## 10 Most Common Python Libraries

### 1. **requests** (HTTP Library)
- **Purpose**: HTTP requests
- **Install**: `pip install requests`
- **Use**: Making HTTP requests, API calls
- **Example**:
  ```python
  import requests
  response = requests.get('https://api.example.com')
  print(response.json())
  ```
- **Documentation**: https://docs.python-requests.org/

### 2. **numpy** (Numerical Computing)
- **Purpose**: Numerical operations, arrays
- **Install**: `pip install numpy`
- **Use**: Mathematical operations, arrays, matrices
- **Example**:
  ```python
  import numpy as np
  arr = np.array([1, 2, 3, 4, 5])
  print(arr.mean())
  ```
- **Documentation**: https://numpy.org/

### 3. **pandas** (Data Analysis)
- **Purpose**: Data manipulation and analysis
- **Install**: `pip install pandas`
- **Use**: DataFrames, CSV/Excel handling, data analysis
- **Example**:
  ```python
  import pandas as pd
  df = pd.read_csv('data.csv')
  print(df.head())
  ```
- **Documentation**: https://pandas.pydata.org/

### 4. **flask** (Web Framework)
- **Purpose**: Web application framework
- **Install**: `pip install flask`
- **Use**: Web APIs, web applications
- **Example**:
  ```python
  from flask import Flask
  app = Flask(__name__)
  
  @app.route('/')
  def hello():
      return 'Hello, World!'
  ```
- **Documentation**: https://flask.palletsprojects.com/

### 5. **django** (Full-Stack Framework)
- **Purpose**: Full-stack web framework
- **Install**: `pip install django`
- **Use**: Complete web applications, admin panel
- **Example**:
  ```python
  from django.http import HttpResponse
  
  def index(request):
      return HttpResponse("Hello, World!")
  ```
- **Documentation**: https://www.djangoproject.com/

### 6. **sqlalchemy** (ORM)
- **Purpose**: Database ORM
- **Install**: `pip install sqlalchemy`
- **Use**: Database operations, ORM
- **Example**:
  ```python
  from sqlalchemy import create_engine
  engine = create_engine('sqlite:///example.db')
  ```
- **Documentation**: https://www.sqlalchemy.org/

### 7. **matplotlib** (Plotting)
- **Purpose**: Data visualization
- **Install**: `pip install matplotlib`
- **Use**: Charts, graphs, plots
- **Example**:
  ```python
  import matplotlib.pyplot as plt
  plt.plot([1, 2, 3, 4])
  plt.show()
  ```
- **Documentation**: https://matplotlib.org/

### 8. **pytest** (Testing)
- **Purpose**: Testing framework
- **Install**: `pip install pytest`
- **Use**: Unit testing, integration testing
- **Example**:
  ```python
  def test_add():
      assert add(2, 3) == 5
  ```
- **Documentation**: https://docs.pytest.org/

### 9. **celery** (Task Queue)
- **Purpose**: Distributed task queue
- **Install**: `pip install celery`
- **Use**: Background tasks, async processing
- **Example**:
  ```python
  from celery import Celery
  app = Celery('tasks')
  
  @app.task
  def add(x, y):
      return x + y
  ```
- **Documentation**: https://docs.celeryproject.org/

### 10. **redis** (Redis Client)
- **Purpose**: Redis database client
- **Install**: `pip install redis`
- **Use**: Caching, session storage
- **Example**:
  ```python
  import redis
  r = redis.Redis(host='localhost', port=6379)
  r.set('key', 'value')
  ```
- **Documentation**: https://redis-py.readthedocs.io/

## Most Popular Python Frameworks

### 1. **Django** (Full-Stack Framework)
- **Install**: `pip install django`
- **Best For**: Full-stack web applications, content management
- **Features**: ORM, admin panel, authentication, templating
- **Example**:
  ```python
  # settings.py
  INSTALLED_APPS = [
      'django.contrib.admin',
      'django.contrib.auth',
      'django.contrib.contenttypes',
  ]
  
  # views.py
  from django.http import HttpResponse
  
  def index(request):
      return HttpResponse("Hello, World!")
  ```

### 2. **Flask** (Micro Framework)
- **Install**: `pip install flask`
- **Best For**: APIs, microservices, small to medium applications
- **Features**: Lightweight, flexible, extensible
- **Example**:
  ```python
  from flask import Flask, jsonify
  
  app = Flask(__name__)
  
  @app.route('/api/users')
  def get_users():
      return jsonify({'users': ['Alice', 'Bob']})
  
  if __name__ == '__main__':
      app.run(debug=True)
  ```

### 3. **FastAPI** (Modern Web Framework)
- **Install**: `pip install fastapi uvicorn`
- **Best For**: High-performance APIs, async applications
- **Features**: Automatic API documentation, type hints, async support
- **Example**:
  ```python
  from fastapi import FastAPI
  
  app = FastAPI()
  
  @app.get("/")
  def read_root():
      return {"Hello": "World"}
  ```

### 4. **Tornado** (Async Web Framework)
- **Install**: `pip install tornado`
- **Best For**: Real-time applications
- **Features**: Async support, WebSockets, high performance
- **Example**:
  ```python
  import tornado.ioloop
  import tornado.web
  
  class MainHandler(tornado.web.RequestHandler):
      def get(self):
          self.write("Hello, World!")
  
  app = tornado.web.Application([(r"/", MainHandler)])
  app.listen(8888)
  tornado.ioloop.IOLoop.current().start()
  ```

### 5. **Pyramid** (Flexible Framework)
- **Install**: `pip install pyramid`
- **Best For**: Large applications, flexible architecture
- **Features**: Flexible, scalable, component-based
- **Example**:
  ```python
  from pyramid.config import Configurator
  from pyramid.response import Response
  
  def hello_world(request):
      return Response('Hello World!')
  
  config = Configurator()
  config.add_route('hello', '/')
  config.add_view(hello_world, route_name='hello')
  app = config.make_wsgi_app()
  ```

## Dependency Management

### requirements.txt

Create a `requirements.txt` file:

```
flask==2.0.1
requests==2.26.0
numpy==1.21.0
pandas==1.3.0
```

Install all dependencies:
```bash
pip install -r requirements.txt
```

### pipenv

```bash
# Install pipenv
pip install pipenv

# Create virtual environment and install dependencies
pipenv install

# Install a package
pipenv install flask

# Activate virtual environment
pipenv shell
```

### Poetry

```bash
# Install poetry
pip install poetry

# Initialize project
poetry init

# Add dependency
poetry add flask

# Install dependencies
poetry install
```

## Project Structure

```
project/
├── requirements.txt    # Dependencies
├── app.py             # Main application
├── config.py          # Configuration
├── models/            # Data models
├── views/             # Views/controllers
├── templates/         # HTML templates
└── static/           # Static files (CSS, JS)
```

## Running Python Applications

```bash
# Run script
python app.py

# Run with module
python -m module_name

# Run Flask app
flask run

# Run Django app
python manage.py runserver

# Run with uvicorn (FastAPI)
uvicorn main:app --reload
```

## Common Patterns

### HTTP Request
```python
import requests

response = requests.get('https://api.example.com/data')
data = response.json()
```

### Database Connection
```python
import sqlite3

conn = sqlite3.connect('example.db')
cursor = conn.cursor()
cursor.execute("SELECT * FROM users")
results = cursor.fetchall()
```

### JSON Handling
```python
import json

# Serialize
data = {'name': 'Alice', 'age': 30}
json_str = json.dumps(data)

# Deserialize
data = json.loads(json_str)
```
