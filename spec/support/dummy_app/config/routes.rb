DummyApp::Application.routes.draw do
  get '/rooms/:id',    to: 'rooms#show',    as: :room
  get '/rooms/:id/photo', to: 'rooms#photo'
  get '/articles/:id', to: 'articles#show', as: :article
end
