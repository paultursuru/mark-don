DummyApp::Application.routes.draw do
  get '/rooms/:id',    to: 'rooms#show',    as: :room
  get '/rooms/:id/photo', to: 'rooms#photo'
  get '/presentation',           to: 'presentations#home'
  get '/presentation/implicit',  to: 'presentations#show'
  get '/presentation/html_only', to: 'presentations#html_only'
  get '/presentation/data',      to: 'presentations#data'
  post '/presentation/webhook',  to: 'presentations#webhook'
  get '/articles/:id', to: 'articles#show', as: :article
end
