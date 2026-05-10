
# Pyluxafor

Github - https://facelessuser.github.io/pyluxa4/

# Install
```bash
brew install hidapi 
pip install pyluxa4 
```

Check the installation
`python3 -m pyluxa4 --version`

# Usage
Pyluxafor has a server and a client. The client sends commands to the server, and it is the server
that actually controls the Luxafor device

## Serve management
The pyluxa4 server runs by default on port 5000. Unfortunately this is the same port used by airplay. so you need to turn that off. 
- Go to System Settings > General > AirPlay & Handoff.
- Find AirPlay Receiver and toggle it Off.

Or use a different port ..

Start the server on port 5001
`python3 -m pyluxa4 serve --token "secrets" --port 5001` 
And verify using `lsof -i :5001`

Help on server commands 
`python3 -m pyluxa4 serve --help` 

Better way to start the server - background, do the logging, and survives no-hup
`nohup python3 -m pyluxa4 serve --token "secrets" --port 5001 > luxafor.log 2>&1 &` 

To kill the server
`python3 -m pyluxa4 kill --token "secrets" --port 5001`

The API command can be used to check if the server is running or not. Note that this does NOT take token as a param

```bash
# Server is running
python3 -m pyluxa4 api --port 5001
{'error': '', 'path': '/pyluxa4/api/version', 'status': 'success', 'version': '1.7', 'version_path': '/pyluxa4/api/v1.7'}

# Server is NOT running
python3 -m pyluxa4 api --port 5001
{'status': 'fail', 'code': 0, 'error': 'Server does not appear to be running'}
```

## Sending Commands to Server
Every command has its help. For example
```bash
# help on pyluxa4
python3 -m pyluxa4 --help
# help on the color command
python3 -m pyluxa4 color --help`
```

Every command sent to server must have the `token` and `port`
`--token "secrets" --port 5001` 

In general, every command will also print out the status - 200 ok, etc. For example
```bash
# Status ok
python3 -m pyluxa4 color green --token "secrets" --port 5001
{'code': 200, 'error': '', 'path': '/pyluxa4/api/v1.7/command/color', 'status': 'success'}

# Status NOT OK
python3 -m pyluxa4 color cscs --token "secrets" --port 5001
{'code': 400, 'error': "400 Bad Request: 'cscs' is not a valid color", 'path': '/pyluxa4/api/v1.7/command/color', 'status': 'fail'}

# Status not OK
python3 -m pyluxa4 color red --token "invalid" --port 5001
{'status': 'fail', 'code': 401, 'error': 'Unauthorized Access'}
```

### Color
Set Color - red blue green cyan magenta yellow white off #RRGGBB
`python3 -m pyluxa4 color green --token "secrets" --port 5001` 
 
To turn off, you can also send OFF
`python3 -m pyluxa4 off`

Brightness is controlled by specifying the value of the color in RGB.
Dim Red : `python3 -m pyluxa4 color "#800000" ` 
Bright Red : `python3 -m pyluxa4 color "#FF0000" `

### Fade 
Fade a color in. High value of speed ==> more time 
`python3 -m pyluxa4 fade red --speed 255 `

Fade off
`python3 -m pyluxa4 fade off --speed 255` 

### Strobe
Strobe a color. Repeat 0 means forever
`python3 -m pyluxa4 strobe red --speed 25 --repeat 0`

### Pattern
Pattern - traffic-light, police, rainbow
`python3 -m pyluxa4 pattern rainbow --repeat 0` 



# Luxafor Documentation

- https://luxafor.co.uk/webhook-api/
- https://luxafor.helpscoutdocs.com/article/25-webhook-api-basics-and-guidelines