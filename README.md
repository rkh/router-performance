# Ruby Router Performance comparison

This project is inspired by [Jeremy Evans'](https://code.jeremyevans.net/) [r10k](https://github.com/jeremyevans/r10k) project.

It compares the performance of various routers for Rack. It is unlikely your main performance bottleneck is the router, but if it is, and your working on improving its performance, this project may be of help.

Built-in routers are:
* hanami-router
* mustermann
* rails
* roda
* sinatra

## Usage

Run `rake report` to generate a report. Run `rake measure:ROUTER` or `rake measure ROUTER=path/to/router` to measure a specific router. See `rake -T` for more tasks.

```console
$ bundle install
Bundle complete! 3 Gemfile dependencies, 4 gems now installed.

$ rake report
Measuring hanami-router   10 20 30 40 50 60 70 80 90 100 200 300 400 500 600 700 800 900 1000 2000 3000 4000 5000 6000 7000 8000 9000 10000
Measuring mustermann      10 20 30 40 50 60 70 80 90 100 200 300 400 500 600 700 800 900 1000 2000 3000 4000 5000 6000 7000 8000 9000 10000
Measuring rails           10 20 30 40 50 60 70 80 90 100 200 300 400 500 600 700 800 900 1000 2000 3000 4000 5000 6000 7000 8000 9000 10000
Measuring roda            10 20 30 40 50 60 70 80 90 100 200 300 400 500 600 700 800 900 1000 2000 3000 4000 5000 6000 7000 8000 9000 10000
Measuring sinatra         10 20 30 40 50 60 70 80 90 100 200 300 400 500 600 700 800 900 1000 2000 3000 4000 5000 6000 7000 8000 9000 10000
Report generated in reports/
```

## What's being measured?

Each router is measured by generating a set number of routes, and then running multiple scenarios against those routers.

The routes are structured as `/segment-aaa/:aaa_id/segment-a/:id(-:slug)(.:format)` and respond to requests with a string in the format of `{number}:{id}:{format}`.
`rake check` is used to validate the router responds correctly.

## Adding routers

To add a router (or test against a custom path with `rake measure ROUTER=path/to/router`), create an `app.rb` file.

This file needs to create `App`, a Rack application that has the correct number of routes defined. It should use `RouterPerformance::Generator` to do so.

Optionally, a `Gemfile` can be added, which will be picked up automatically.

## AI usage

The ERB file for generating the HTML report has been created with the help of Claude Code. The rest of this project has been written by a human.
